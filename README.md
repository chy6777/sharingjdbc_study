<div align="center">

# ShardingJDBC 分库分表学习项目

**从零到一，通过动手实验掌握 ShardingSphere JDBC 核心分片能力**

![Java](https://img.shields.io/badge/Java-17-orange)
![Spring Boot](https://img.shields.io/badge/Spring%20Boot-2.7.18-green)
![ShardingSphere](https://img.shields.io/badge/ShardingSphere-5.3.2-blue)
![MyBatis-Plus](https://img.shields.io/badge/MyBatis--Plus-3.5.5-red)
![MySQL](https://img.shields.io/badge/MySQL-8.0-blue)
![License](https://img.shields.io/badge/License-MIT-yellow)

## 项目简介

本项目是一个 **ShardingJDBC 分库分表学习平台**，包含从基础到进阶的 **8 个实验阶段(进阶部分在node/themore.md中)**，覆盖了 ShardingSphere JDBC 最核心的分片能力。每个阶段对应一种分片策略，配有完整的前端页面和详细的观察指南，通过**插入数据 → 观察SQL路由日志 → MySQL直接验证**三步法，让你真正理解分库分表的运作原理。

**不是 Demo，是学习工具。** 每个操作都有明确的观察目标，每个配置都有注释说明。

---

## 学习阶段总览

|   阶段   | 表名                               | 分片策略             | 分片键                   | 核心知识点                             |
| :------: | ---------------------------------- | -------------------- | ------------------------ | -------------------------------------- |
| Phase 1  | `tb_user`                          | MOD                  | `id`                     | 最基础的取模分片，理解路由日志         |
| Phase 2  | `tb_user_phone`                    | HASH_MOD + INLINE    | `phone`                  | 字符串分片键的哈希处理                 |
| Phase 3a | `tb_voucher`                       | MOD + INLINE         | `id`                     | 分片算法复用，与 Phase 1 对比          |
| Phase 3b | `tb_seckill_voucher`               | MOD + INLINE(intdiv) | `voucher_id`             | `intdiv(2)%2` 连续ID分组路由           |
| Phase 4  | `tb_voucher_order`                 | 双键: MOD + MOD      | `user_id` / `voucher_id` | 库键与表键不同，精确/半精确/全扫描对比 |
| Phase 5  | `tb_shop`                          | 广播表               | 无                       | 不分片，INSERT自动同步所有库           |
| Phase 6  | `tb_config`                        | 读写分离             | 无                       | 写走主库，读走从库                     |
| Phase 7  | `tb_voucher` + `tb_voucher_detail` | 绑定表               | `id`                     | JOIN不产生笛卡尔积                     |

---

## 快速开始

### 环境要求

- **JDK 17+**
- **MySQL 8.0+**
- **Maven 3.6+**

### 1. 克隆项目

```bash
git clone https://github.com/your-username/sharingjdbc-study.git
cd sharingjdbc-study
```

### 2. 初始化数据库

```bash
mysql -u root -p < sql/init.sql
```

这会创建 `hmdp_0` 和 `hmdp_1` 两个数据库，并在每个库中建立所有物理分片表。

### 3. 修改数据库配置

编辑 `src/main/resources/shardingsphere.yml`，将 `username` 和 `password` 修改为你的 MySQL 账号：

```yaml
dataSources:
  ds_0_write:
    username: root
    password: your_password    # ← 修改这里
  ds_0_read:
    username: root
    password: your_password    # ← 修改这里
  ds_1_write:
    username: root
    password: your_password    # ← 修改这里
  ds_1_read:
    username: root
    password: your_password    # ← 修改这里
```

### 4. 启动项目

```bash
mvn spring-boot:run
```

### 5. 访问学习平台

浏览器打开：**http://localhost:8080/index.html**

---

## 项目结构

```
sharingjdbc-study/
├── sql/
│   └── init.sql                          # 数据库初始化脚本(2库,20+张物理表)
│
├── src/main/java/com/study/sharding/
│   ├── ShardingStudyApplication.java     # 启动类
│   ├── common/
│   │   └── R.java                        # 统一返回对象
│   ├── entity/                           # 实体类
│   │   ├── User.java                     # Phase 1
│   │   ├── UserPhone.java               # Phase 2
│   │   ├── Voucher.java                 # Phase 3a / Phase 7
│   │   ├── SeckillVoucher.java          # Phase 3b
│   │   ├── VoucherOrder.java            # Phase 4
│   │   ├── Shop.java                    # Phase 5 (广播表)
│   │   ├── Config.java                  # Phase 6 (读写分离)
│   │   └── VoucherDetail.java           # Phase 7 (绑定表)
│   ├── mapper/                           # MyBatis-Plus Mapper
│   │   ├── UserMapper.java
│   │   ├── UserPhoneMapper.java
│   │   ├── VoucherMapper.java
│   │   ├── SeckillVoucherMapper.java
│   │   ├── VoucherOrderMapper.java
│   │   ├── ShopMapper.java
│   │   ├── ConfigMapper.java
│   │   └── VoucherDetailMapper.java     # 含跨表JOIN自定义SQL
│   └── controller/                       # REST 接口
│       ├── UserController.java
│       ├── UserPhoneController.java
│       ├── VoucherController.java
│       ├── SeckillVoucherController.java
│       ├── VoucherOrderController.java
│       ├── ShopController.java
│       ├── ConfigController.java
│       └── VoucherDetailController.java
│
├── src/main/resources/
│   ├── application.yml                   # Spring Boot 配置
│   ├── shardingsphere.yml                # ★ ShardingJDBC 分片规则配置
│   └── static/
│       └── index.html                    # 前端学习平台页面
│
└── pom.xml
```

---

## 分片策略详解

### Phase 1 — MOD 取模分片

```
分片键: id
库路由: id % 2 → ds_0 (偶数) 或 ds_1 (奇数)
表路由: id % 2 → tb_user_0 (偶数) 或 tb_user_1 (奇数)

效果: id=100 → ds_0.tb_user_0
      id=101 → ds_1.tb_user_1
```

**学习目标：** 理解"逻辑表"到"物理表"的映射；观察精确路由（1条SQL）与全库扫描（4条SQL）的差异。

### Phase 2 — HASH_MOD 哈希取模分片

```
分片键: phone (字符串类型)
库路由: HASH_MOD(phone) → hashCode(phone) % 2
表路由: Math.abs(phone.hashCode()) % 2

效果: 字符串不能直接取模，需要先 hashCode() 再取模
      相同手机号一定路由到同一分片
```

**学习目标：** 理解字符串分片键的处理方式；对比 MOD 和 HASH_MOD 的适用场景。

### Phase 3b — INLINE 表达式分片（intdiv）

```
分片键: voucher_id
路由表达式: (voucher_id.intdiv(2)) % 2

路由规律:
  id=1 → _0    id=2 → _1
  id=3 → _1    id=4 → _0
  id=5 → _0    id=6 → _1
  连续两个ID交替落在不同表中
```

**学习目标：** 理解 Groovy 表达式的自定义路由逻辑；对比 `% 2` 与 `intdiv(2) % 2` 的区别。

### Phase 4 — 双分片键（最复杂的场景）

```
库分片键: user_id    → user_id % 2 决定去哪个库
表分片键: voucher_id → voucher_id % 2 决定去哪张表

三种查询方式对比:
┌──────────────────┬────────────┬──────────────┐
│ 查询方式          │ SQL 条数    │ 路由范围      │
├──────────────────┼────────────┼──────────────┤
│ 精确(双键齐备)    │ 1 条       │ 1库1表       │
│ 半精确(仅库键)    │ 2 条       │ 1库2表       │
│ 全扫描(无分片键)  │ 4 条       │ 2库4表       │
└──────────────────┴────────────┴──────────────┘
```

**学习目标：** 理解分库键和分表键可以不同；掌握不同查询条件下的路由行为差异。

### Phase 5 — 广播表

```
配置: broadcastTables: - tb_shop

行为:
  INSERT → 同时发送到 ds_0 和 ds_1 (两条SQL)
  SELECT → 只从一个库读取 (一条SQL，因为数据一样)
  UPDATE → 同时发送到 ds_0 和 ds_1
```

**学习目标：** 理解广播表的适用场景（数据量小、常与分片表JOIN）；观察写放大、读正常的路由特征。

### Phase 6 — 读写分离

```
配置: !READWRITE_SPLITTING

架构: 物理数据源 → 读写分离(合并为逻辑数据源) → 分库分表(路由到物理表)

行为:
  INSERT/UPDATE/DELETE → ds_X_write (主库)
  SELECT              → ds_X_read  (从库)
```

**学习目标：** 理解读写分离的路由机制；观察SQL日志中数据源名称的变化（write vs read）。

### Phase 7 — 绑定表

```
配置: bindingTables: - tb_voucher, tb_voucher_detail

两表分片策略完全相同 (id % 2)，配置为绑定表后:

┌──────────────────────┬────────────┬────────────────────────┐
│ 场景                  │ SQL 条数    │ 说明                    │
├──────────────────────┼────────────┼────────────────────────┤
│ 带分片键 + 绑定表     │ 1 条       │ 精确路由到同一分片       │
│ 带分片键 + 不绑定     │ 2~4 条     │ 笛卡尔积，每张表都JOIN   │
│ 不带分片键 + 绑定表   │ 4 条       │ 绑定表无法帮助           │
│ 不带分片键 + 不绑定   │ 4 条       │ 最差情况                 │
└──────────────────────┴────────────┴────────────────────────┘
```

**学习目标：** 理解绑定表如何避免 JOIN 笛卡尔积；理解绑定表的前提条件（相同分片策略）。

---

## 技术栈

| 组件                    | 版本               | 作用                    |
| ----------------------- | ------------------ | ----------------------- |
| **Java**                | 17                 | 运行环境                |
| **Spring Boot**         | 2.7.18             | 应用框架                |
| **ShardingSphere JDBC** | 5.3.2              | 分库分表 + 读写分离引擎 |
| **MyBatis-Plus**        | 3.5.5              | ORM 框架，简化 CRUD     |
| **HikariCP**            | (Spring Boot 内置) | 数据库连接池            |
| **MySQL**               | 8.0+               | 底层物理数据库          |
| **原生 HTML/JS**        | —                  | 前端学习页面，零依赖    |

---

## 学习建议

### 方法：三步验证法

1. **操作** — 在前端页面插入/查询数据
2. **观察** — 查看控制台 `Actual SQL` 日志中的路由结果
3. **验证** — 到 MySQL 中直接查询物理表，确认数据分布

### 核心观察日志格式

```
Logic SQL: INSERT INTO tb_user ( id, phone, nick_name ) VALUES ( ?, ?, ? )
                ↑ 代码中写的SQL，使用逻辑表名

Actual SQL: ds_1_write ::: INSERT INTO tb_user_1 ( id, phone, nick_name ) VALUES ( ?, ?, ? )
                ↑ 实际发送到数据库的SQL，使用物理表名和物理数据源
                  ds_1 → 路由到库1
                  _write → 写操作走主库
                  tb_user_1 → 路由到表1
```

### 验证SQL参考

```sql
-- 检查 Phase 1 数据分布
SELECT * FROM hmdp_0.tb_user_0;  -- 偶数ID
SELECT * FROM hmdp_1.tb_user_1;  -- 奇数ID

-- 检查 Phase 4 双分片键数据分布
SELECT * FROM hmdp_0.tb_voucher_order_0;  -- userId偶, voucherId偶
SELECT * FROM hmdp_0.tb_voucher_order_1;  -- userId偶, voucherId奇
SELECT * FROM hmdp_1.tb_voucher_order_0;  -- userId奇, voucherId偶
SELECT * FROM hmdp_1.tb_voucher_order_1;  -- userId奇, voucherId奇

-- 检查 Phase 5 广播表数据一致性
SELECT * FROM hmdp_0.tb_shop;
SELECT * FROM hmdp_1.tb_shop;  -- 应与上一条完全一致
```

---

## 覆盖度评估

```
分库分表核心原理       ██████████████████████████████  90%  ✅
分片策略与算法         ████████████████████████████    85%  ✅
SQL路由与执行原理      ████████████████████████████    80%  ✅
广播表                ██████████████████████████████  90%  ✅
绑定表                ██████████████████████████      75%  ✅
读写分离              ██████████████████████████      70%  ✅
配置体系              ██████████████████████████████  95%  ✅
分布式事务            ░░░░░░░░░░░░░░░░░░░░░░          0%  (按需扩展)
数据加密 / 影子库      ░░░░░░░░░░░░░░░░░░░░░░          0%  (按需扩展)
```

---

## 后续扩展方向

| 方向           | 说明                                     | 参考                                                         |
| -------------- | ---------------------------------------- | ------------------------------------------------------------ |
| 分布式事务     | 分库后跨库操作的一致性保障（XA / Seata） | [ShardingSphere 分布式事务文档](https://shardingsphere.apache.org/document/current/en/features/transaction/) |
| 数据加密       | 对敏感字段做透明加解密                   | [ShardingSphere 数据加密文档](https://shardingsphere.apache.org/document/current/en/features/encrypt/) |
| 影子库压测     | 将压测流量路由到影子库                   | [ShardingSphere 影子库文档](https://shardingsphere.apache.org/document/current/en/features/shadow/) |
| 自定义分片算法 | 实现 `StandardShardingAlgorithm` 接口    | [自定义算法开发指南](https://shardingsphere.apache.org/document/current/en/dev-manual/sharding/) |
| 数据迁移与扩容 | 从 2 库扩展到 N 库的不停机方案           | 结合 ElasticJob 或 DistSQL                                   |

---

## License

MIT License