# ShardingJDBC 分库分表 完整学习指南

---

## 准备工作

启动项目后，打开两个窗口：

- **浏览器** → `http://localhost:8080/index.html`
- **MySQL 终端**（或 Navicat/DBeaver），连接上 `hmdp_0` 和 `hmdp_1` 两个库

控制台日志中重点关注这一行格式：
```
Logic SQL: INSERT INTO tb_user ...
Actual SQL: ds_0 ::: INSERT INTO tb_user_0 ...
```

> `Logic SQL` 是你代码中写的逻辑SQL，`Actual SQL` 是 ShardingJDBC 真正发给 MySQL 的物理SQL。`ds_0` 说明路由到了第一个库，`tb_user_0` 说明路由到了第一张表。

---

## Phase 1: tb_user — MOD 分片（最基础）

### 分片规则回顾

```
库路由: id % 2 → 0 去 hmdp_0, 1 去 hmdp_1
表路由: id % 2 → 0 去 tb_user_0, 1 去 tb_user_1
```

因此：`id=偶数 → hmdp_0.tb_user_0`，`id=奇数 → hmdp_1.tb_user_1`

### 步骤 1.1 — 插入第一条数据

在"用户"Tab中：
- 手机号填 `13800000001`
- 昵称填 `张三`
- 点击"插入"

**观察控制台日志：**

```
Logic SQL: INSERT INTO tb_user ( id,phone,nick_name ) VALUES ( ?, ?, ? )
Actual SQL: ds_1 ::: INSERT INTO tb_user_1 ( id, phone, nick_name ) VALUES ( ?, ?, ? )
```

你会发现：
- **Logic SQL** 中表名是 `tb_user`（逻辑表名）
- **Actual SQL** 中表名变成了 `tb_user_1`（物理表名）
- ShardingJDBC 自动帮你计算了 `id` 的值，判断应该去 `ds_1` 库的 `tb_user_1` 表

**去 MySQL 验证：**
```sql
USE hmdp_0;
SELECT * FROM tb_user_0;   -- 应该是空的
SELECT * FROM tb_user_1;   -- 应该是空的

USE hmdp_1;
SELECT * FROM tb_user_0;   -- 应该是空的
SELECT * FROM tb_user_1;   -- 应该有你刚插入的数据 ✅
```

### 步骤 1.2 — 插入第二条数据

- 手机号填 `13800000002`
- 昵称填 `李四`

**观察日志**：这次路由可能到了 `ds_0` 的 `tb_user_0`，因为雪花ID是递增的，这次生成的 ID 可能是偶数。

**验证：**
```sql
USE hmdp_0;
SELECT * FROM tb_user_0;   -- 这次可能有数据了
SELECT * FROM tb_user_1;
```

### 步骤 1.3 — 继续插入第三条数据

- 手机号填 `13800000003`
- 昵称填 `王五`

**观察日志**，再次确认路由到了哪个分片。

**小结**：插入3条后，分别在两个库中查询，验证数据是否按 id 奇偶分布到了正确的表。

### 步骤 1.4 — 按 ID 精确查询（重点观察）

假设刚才插入的某条数据 ID 是 `1234567890123456789`（举例），在"按ID查询"中输入这个 ID，点击"查询"。

**观察日志：**
```
Logic SQL: SELECT id, phone, password, nick_name, icon, create_time, update_time 
           FROM tb_user WHERE id = ?
Actual SQL: ds_1 ::: SELECT id, phone, ... FROM tb_user_1 WHERE id = ?
```

关键发现：
- **只生成了1条 Actual SQL**
- ShardingJDBC 根据查询条件中的 `id` 值，直接算出了 `id % 2 = 1`，所以只查 `ds_1.tb_user_1`
- **完全不会去查其他3张表**，这就是"精确路由"，效率最高

### 步骤 1.5 — 查询全部（重点对比）

点击"查询全部"。

**观察日志：**
```
Actual SQL: ds_0 ::: SELECT id, phone, ... FROM tb_user_0
Actual SQL: ds_0 ::: SELECT id, phone, ... FROM tb_user_1
Actual SQL: ds_1 ::: SELECT id, phone, ... FROM tb_user_0
Actual SQL: ds_1 ::: SELECT id, phone, ... FROM tb_user_1
```

关键发现：
- **生成了4条 Actual SQL**
- 因为查询条件没有分片键 `id`，ShardingJDBC 无法判断数据在哪个分片
- 所以必须**遍历全部 2库 × 2表 = 4 张物理表**，然后将结果合并返回
- 这就是"全库扫描"，数据量大时性能会很差

### 步骤 1.6 — 小练习

```
练习题：
1. 插入 id=100 的数据（用MySQL直接插入到 hmdp_0.tb_user_0）
   然后在前端按 id=100 查询，会发生什么？

2. 如果查询条件是 WHERE phone = '13800000001' 而不是 WHERE id = ?，
   控制台会生成几条SQL？为什么？（提示：phone 不是分片键）
```

---

## Phase 2: tb_user_phone — HASH_MOD 分片

### 分片规则回顾

```
phone 是字符串，不能直接 % 2
库路由: HASH_MOD(phone) → hashCode(phone) 对2取模
表路由: INLINE 表达式 → Math.abs(phone.hashCode()) % 2
```

### 步骤 2.1 — 插入数据并观察

依次插入：
- `13800000001` → 观察路由到 ds_?.tb_user_phone_?
- `13800000002` → 观察路由到 ds_?.tb_user_phone_?
- `13900000001` → 观察路由到 ds_?.tb_user_phone_?
- `13900000002` → 观察路由到 ds_?.tb_user_phone_?

**观察日志**：注意对比 `13800000001` 和 `13900000001` 是否落在同一个分片。

**关键知识点：** 不同手机号的 `hashCode()` 可能相同也可能不同，所以路由结果是不确定的，不像 MOD 那样有固定规律。

### 步骤 2.2 — 按手机号查询

输入 `13800000001` 查询。

**观察日志：**
```
Logic SQL: SELECT ... FROM tb_user_phone WHERE phone = ?
Actual SQL: ds_X ::: SELECT ... FROM tb_user_phone_Y WHERE phone = ?
```

只生成了 **1条 SQL**。因为 `phone` 同时是库分片键和表分片键，ShardingJDBC 直接计算出了精确的分片位置。

### 步骤 2.3 — 验证 hashCode 路由

在控制台或任意 Java 工具中执行：
```java
System.out.println("13800000001".hashCode());  // 比如 491174850
System.out.println("13800000001".hashCode() % 2);  // 0 或 1

System.out.println("13900000001".hashCode());  // 比如 491274851
System.out.println("13900000001".hashCode() % 2);  // 可能不同
```

把计算结果与实际路由对比，加深理解。

### 步骤 2.4 — 小练习

```
练习题：
1. MOD 和 HASH_MOD 的区别是什么？为什么字符串要用 HASH_MOD？
2. 如果两个不同手机号的 hashCode % 2 相同，它们会被路由到同一张表吗？
   这会不会造成数据倾斜（某张表数据特别多）？
```

---

## Phase 3a: tb_voucher — 与 tb_user 对比

### 步骤 3.1 — 插入数据

- 商铺ID填 `1`，标题填 `50元优惠券`，支付金额填 `5000`
- 再插入一条，观察路由

**观察日志**：路由规则和 tb_user 完全一样（都是 `id % 2`），只是表名不同。

### 步骤 3.2 — 对比理解

```
tb_user:        ds_${id % 2} . tb_user_${id % 2}
tb_voucher:     ds_${id % 2} . tb_voucher_${id % 2}
```

**关键知识点：** 同一个分片算法（MOD, sharding-count=2）可以被多个表复用。每个表定义自己的 `databaseStrategy` 和 `tableStrategy`，但底层的算法配置只写一次。

---

## Phase 3b: tb_seckill_voucher — INLINE(intdiv) 分片

### 分片规则回顾

```
普通 % 2:  1→1, 2→0, 3→1, 4→0, 5→1, 6→0  (奇偶交替)
intdiv % 2: 1→0, 2→1, 3→1, 4→0, 5→0, 6→1  (两两分组交替)
```

计算过程（以 `intdiv(2) % 2` 为例）：

| voucher_id | intdiv(2) | % 2 | 路由到表 |
|:-----------:|:---------:|:---:|:--------:|
| 1 | 0 | 0 | _0 |
| 2 | 1 | 1 | _1 |
| 3 | 1 | 1 | _1 |
| 4 | 2 | 0 | _0 |
| 5 | 2 | 0 | _0 |
| 6 | 3 | 1 | _1 |
| 7 | 3 | 1 | _1 |
| 8 | 4 | 0 | _0 |

规律：**连续两个ID会落在同一张表，然后交替切换**。

### 步骤 4.1 — 批量插入验证

依次插入 voucher_id 为 1、2、3、4、5、6 的秒杀优惠券记录。

**去 MySQL 验证分布：**
```sql
SELECT voucher_id, stock FROM hmdp_0.tb_seckill_voucher_0;
-- 预期: voucher_id 为 1, 4, 5 的数据

SELECT voucher_id, stock FROM hmdp_0.tb_seckill_voucher_1;
-- 预期: voucher_id 为 2, 3, 6 的数据

-- hmdp_1 库同理
```

### 步骤 4.2 — 对比两种取模

```
普通 id % 2:    数据按奇偶天然分成两半
intdiv(2) % 2:  数据按两两分组交替分，连续ID不会全在同一张表
```

**思考：** 什么场景下 `intdiv` 比普通取模更合适？（提示：如果业务经常按连续ID范围查询，`intdiv` 让相邻数据分散，减少单表热点）

---

## Phase 4: tb_voucher_order — 双分片键（核心重点）

### 分片规则回顾

```
库路由键: user_id    → user_id % 2 决定去哪个库
表路由键: voucher_id → voucher_id % 2 决定去哪张表
```

这意味着 `user_id` 和 `voucher_id` **各自负责一个维度的路由**。

| user_id | voucher_id | 路由结果 |
|:-------:|:----------:|:--------:|
| 1 (奇) | 2 (偶) | ds_1 . tb_voucher_order_0 |
| 1 (奇) | 3 (奇) | ds_1 . tb_voucher_order_1 |
| 2 (偶) | 2 (偶) | ds_0 . tb_voucher_order_0 |
| 2 (偶) | 3 (奇) | ds_0 . tb_voucher_order_1 |

### 步骤 5.1 — 插入数据

依次插入4条订单：
- userId=1, voucherId=2
- userId=1, voucherId=3
- userId=2, voucherId=2
- userId=2, voucherId=3

**每次插入都观察日志**，确认路由到了哪个库哪张表。

### 步骤 5.2 — 精确查询（最优）

同时输入 `userId=1` 和 `voucherId=3`，点击"精确查询"。

**观察日志：**
```
Logic SQL: SELECT ... FROM tb_voucher_order WHERE user_id = ? AND voucher_id = ?
Actual SQL: ds_1 ::: SELECT ... FROM tb_voucher_order_1 WHERE user_id = ? AND voucher_id = ?
```

**只有1条SQL！** ShardingJDBC 同时利用了两个分片键：
- `user_id=1 → 1 % 2 = 1 → ds_1`
- `voucher_id=3 → 3 % 2 = 1 → tb_voucher_order_1`

精确定位到了 `ds_1.tb_voucher_order_1`，完全不需要扫描其他分片。

### 步骤 5.3 — 半精确查询（只带 user_id）

只输入 `userId=1`，点击"按userId查询"。

**观察日志：**
```
Actual SQL: ds_1 ::: SELECT ... FROM tb_voucher_order_0 WHERE user_id = ?
Actual SQL: ds_1 ::: SELECT ... FROM tb_voucher_order_1 WHERE user_id = ?
```

**生成了2条SQL！** 原因分析：
- `user_id=1 → 1 % 2 = 1 → ds_1` ✅ 库路由成功，只查 ds_1
- 但查询条件没有 `voucher_id`，ShardingJDBC 无法判断去哪张表
- 所以必须扫描 `ds_1` 中的**所有表**（`_0` 和 `_1`）
- 结果：**2条SQL，都在 ds_1 库中**

### 步骤 5.4 — 查询全部（全库扫描）

点击"查询全部"。

**观察日志：**
```
Actual SQL: ds_0 ::: SELECT ... FROM tb_voucher_order_0
Actual SQL: ds_0 ::: SELECT ... FROM tb_voucher_order_1
Actual SQL: ds_1 ::: SELECT ... FROM tb_voucher_order_0
Actual SQL: ds_1 ::: SELECT ... FROM tb_voucher_order_1
```

**4条SQL！** 两个分片键都没有，ShardingJDBC 只能全库全表扫描。

### 步骤 5.5 — 三种查询方式对比总结

| 查询方式 | SQL条件 | 实际SQL条数 | 路由范围 | 性能 |
|:---------:|:--------|:-----------:|:--------:|:----:|
| 精确查询 | `user_id=? AND voucher_id=?` | 1条 | 1库1表 | 最优 |
| 半精确 | `user_id=?` | 2条 | 1库2表 | 中等 |
| 全表扫描 | 无条件 | 4条 | 2库4表 | 最差 |

### 步骤 5.6 — MySQL 直接验证

```sql
-- 查 ds_0 的两张表
SELECT * FROM hmdp_0.tb_voucher_order_0;
SELECT * FROM hmdp_0.tb_voucher_order_1;

-- 查 ds_1 的两张表
SELECT * FROM hmdp_1.tb_voucher_order_0;
SELECT * FROM hmdp_1.tb_voucher_order_1;
```

验证：`userId=1` 的数据是否**只在 hmdp_1** 中？`voucherId=2` 的数据是否**只在 `_0` 表**中？

### 步骤 5.7 — 深度练习

```
练习题：

1. 假设业务中最常见的查询是 "根据 userId 查某用户的所有订单"，
   当前的分片策略（userId 分库，voucherId 分表）合理吗？
   有什么优化方案？

2. 如果把分片策略改成 "userId 既分库又分表"：
   库: userId % 2, 表: userId % 2
   那么按 userId 查询只需要1条SQL，但按 voucherId 查询需要4条SQL。
   这说明了什么？

3. 分片键的选择原则是什么？
   （提示：选查询频率最高的条件作为分片键）
```

---

## Phase 5: tb_shop — 广播表

### 步骤 6.1 — 插入数据

- 商铺名填 `广播测试店`
- 地址填 `测试路100号`
- 均价填 `120`
- 点击"插入"

**观察日志：**
```
Logic SQL: INSERT INTO tb_shop ( id, name, ... ) VALUES ( ?, ?, ... )
Actual SQL: ds_0 ::: INSERT INTO tb_shop ( id, name, ... ) VALUES ( ?, ?, ... )
Actual SQL: ds_1 ::: INSERT INTO tb_shop ( id, name, ... ) VALUES ( ?, ?, ... )
```

关键发现：
- **一条逻辑SQL变成了两条物理SQL**
- ShardingJDBC 自动将 INSERT **广播到了所有数据源**（ds_0 和 ds_1）
- 这就是"广播"的含义——每个库都有一份完全相同的数据

### 步骤 6.2 — MySQL 验证数据一致性

```sql
SELECT * FROM hmdp_0.tb_shop;
SELECT * FROM hmdp_1.tb_shop;
```

两个库的结果**完全一致**。

### 步骤 6.3 — 查询行为

按 ID 查询或查询全部。

**观察日志：**
```
Actual SQL: ds_0 ::: SELECT ... FROM tb_shop WHERE id = ?
```

只生成了 **1条SQL**，只查了 `ds_0` 一个库。

**为什么 INSERT 广播到两个库，但 SELECT 只查一个库？**
- 因为广播表在所有库中的数据完全一样
- 查任意一个库的结果都是正确的
- ShardingJDBC 默认只从第一个数据源读取，避免重复查询

### 步骤 6.4 — 更新行为

如果前端有更新商铺的功能，尝试修改商铺名。

**观察日志：**
```
Actual SQL: ds_0 ::: UPDATE tb_shop SET name = ? WHERE id = ?
Actual SQL: ds_1 ::: UPDATE tb_shop SET name = ? WHERE id = ?
```

UPDATE 也是广播的，两个库同时更新，保持数据一致。

### 步骤 6.5 — 小练习

```
练习题：

1. 广播表适用于什么场景？
   （提示：数据量小、变更少、经常需要与分片表做 JOIN）

2. 如果 tb_shop 有10万条数据，还适合用广播表吗？
   为什么？

3. 广播表与分片表做 JOIN 时，为什么不会跨库？
   （提示：因为广播表在每个库都有一份完整数据，
    所以分片表在哪个库，JOIN 就在那个库的广播表上执行）
```

---

## 综合实验：跨表 JOIN 场景

### 实验目标

理解广播表与分片表 JOIN 的路由行为。

### SQL（通过 MyBatis 的 XML 或者直接在 MySQL 中执行对比）

```sql
-- 这条SQL在ShardingJDBC中会怎样路由？
SELECT v.title, v.pay_value, s.name AS shop_name
FROM tb_voucher v
JOIN tb_shop s ON s.id = v.shop_id
WHERE v.id = ?
```

**预期路由行为：**
1. ShardingJDBC 根据 `v.id` 计算出 `tb_voucher` 应该在哪个分片（比如 ds_0.tb_voucher_0）
2. `tb_shop` 是广播表，在 ds_0 中也有完整数据
3. 所以这条 JOIN 只在 `ds_0` 一个库中执行，不会跨库

---

## 常见问题自查表

| 现象 | 可能原因 | 排查方法 |
|------|---------|---------|
| 插入时报 `Duplicate entry` | 雪花ID冲突或唯一键冲突 | 检查 phone 是否重复 |
| 查询全部返回重复数据 | 分片键值冲突 | 检查两个分片键的值组合 |
| 控制台没有SQL日志 | `sql-show` 没开启 | 检查 shardingsphere.yml 中 `sql-show: true` |
| 路由结果与预期不符 | hashCode 计算差异 | 用 Java 代码手动算 hashCode % 2 对比 |
| 启动报 `No suitable driver` | 驱动配置错误 | 确认 `ShardingSphereDriver` 配置正确 |

---

## 最终检验清单

完成以上所有步骤后，你应该能够回答以下问题：

```
□ 1. ShardingJDBC 的"逻辑表"和"物理表"分别指什么？
□ 2. 分片策略中 databaseStrategy 和 tableStrategy 各自控制什么？
□ 3. MOD 和 HASH_MOD 算法的区别是什么？各自适用什么类型的分片键？
□ 4. INLINE 表达式中 intdiv(2) % 2 的路由规律是什么？
□ 5. 什么情况下 ShardingJDBC 只发1条SQL？什么情况下会发多条？
□ 6. 广播表的 INSERT、SELECT、UPDATE 分别是怎样的路由行为？
□ 7. 分库键和分表键可以不同吗？这会带来什么查询上的限制？
□ 8. 如何选择分片键？选择的原则是什么？
□ 9. 全库扫描（广播查询）的性能风险是什么？如何避免？
□ 10. ShardingJDBC 与客户端应用的关系是什么？它是一个独立的中间件吗？
```

如果你能全部回答正确，说明你已经掌握了 ShardingJDBC 的核心知识。