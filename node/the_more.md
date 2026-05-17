# 阶段二补充：读写分离 + 绑定表

以下是需要改动和新增的全部内容。我会标注清楚哪些文件是**替换**的，哪些是**新增**的。

---

## 1. SQL 补充（追加到 init.sql 末尾）

```sql
-- ============================================================
-- Phase 6: tb_config — 读写分离演示表（仅在 hmdp_0 中）
-- 不分片，单纯演示读写分离路由
-- ============================================================

USE hmdp_0;

CREATE TABLE IF NOT EXISTS tb_config (
    id          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    config_key  VARCHAR(128) NOT NULL COMMENT '配置键',
    config_val  VARCHAR(512) DEFAULT NULL COMMENT '配置值',
    remark      VARCHAR(256) DEFAULT NULL COMMENT '备注',
    create_time DATETIME     DEFAULT CURRENT_TIMESTAMP,
    update_time DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_key (config_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO tb_config (config_key, config_val, remark) VALUES
('site.name', 'ShardingJDBC学习平台', '站点名称'),
('site.version', '1.0', '版本号');


-- ============================================================
-- Phase 7: tb_voucher_detail — 绑定表演示（与 tb_voucher 同分片策略）
-- 两张表都按 id MOD 2 分片，配置为绑定表后 JOIN 只路由到同一分片
-- ============================================================

USE hmdp_0;

CREATE TABLE IF NOT EXISTS tb_voucher_detail_0 (
    id           BIGINT       NOT NULL COMMENT '主键(与tb_voucher.id相同)',
    voucher_id   BIGINT       NOT NULL COMMENT '关联优惠券id',
    description  TEXT         DEFAULT NULL COMMENT '详细描述',
    usage_notes  VARCHAR(1024) DEFAULT NULL COMMENT '使用须知',
    create_time  DATETIME     DEFAULT CURRENT_TIMESTAMP,
    update_time  DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_voucher_detail_1 (
    id           BIGINT       NOT NULL COMMENT '主键(与tb_voucher.id相同)',
    voucher_id   BIGINT       NOT NULL COMMENT '关联优惠券id',
    description  TEXT         DEFAULT NULL COMMENT '详细描述',
    usage_notes  VARCHAR(1024) DEFAULT NULL COMMENT '使用须知',
    create_time  DATETIME     DEFAULT CURRENT_TIMESTAMP,
    update_time  DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

USE hmdp_1;

CREATE TABLE IF NOT EXISTS tb_voucher_detail_0 (
    id           BIGINT       NOT NULL,
    voucher_id   BIGINT       NOT NULL,
    description  TEXT         DEFAULT NULL,
    usage_notes  VARCHAR(1024) DEFAULT NULL,
    create_time  DATETIME     DEFAULT CURRENT_TIMESTAMP,
    update_time  DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_voucher_detail_1 (
    id           BIGINT       NOT NULL,
    voucher_id   BIGINT       NOT NULL,
    description  TEXT         DEFAULT NULL,
    usage_notes  VARCHAR(1024) DEFAULT NULL,
    create_time  DATETIME     DEFAULT CURRENT_TIMESTAMP,
    update_time  DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

---

## 2. 完整替换 shardingsphere.yml

```yaml
# ============================================================
# ShardingSphere JDBC 配置（阶段二完整版）
#
# 架构层级（从底到上）：
#   物理数据源(ds_X_write/read)
#     → 读写分离(!READWRITE_SPLITTING → 逻辑数据源 ds_X)
#       → 分库分表(!SHARDING → 逻辑表路由到物理表)
#
# 学习要点：
#   1. 读写分离：写操作 → _write 数据源，读操作 → _read 数据源
#   2. 绑定表：相同分片策略的表做 JOIN 时只路由到同一分片
#   3. 组合规则：读写分离 + 分库分表可以叠加使用
# ============================================================

dataSources:
  # ========== 分库分表数据源（带读写分离） ==========
  ds_0_write:
    dataSourceClassName: com.zaxxer.hikari.HikariDataSource
    driverClassName: com.mysql.cj.jdbc.Driver
    jdbcUrl: jdbc:mysql://127.0.0.1:3306/hmdp_0?useUnicode=true&characterEncoding=UTF-8&serverTimezone=Asia/Shanghai
    username: root
    password: root
    hikari:
      minimum-idle: 5
      maximum-pool-size: 20
      connection-timeout: 30000
  ds_0_read:
    dataSourceClassName: com.zaxxer.hikari.HikariDataSource
    driverClassName: com.mysql.cj.jdbc.Driver
    jdbcUrl: jdbc:mysql://127.0.0.1:3306/hmdp_0?useUnicode=true&characterEncoding=UTF-8&serverTimezone=Asia/Shanghai
    username: root
    password: root
    hikari:
      minimum-idle: 5
      maximum-pool-size: 20
      connection-timeout: 30000
  ds_1_write:
    dataSourceClassName: com.zaxxer.hikari.HikariDataSource
    driverClassName: com.mysql.cj.jdbc.Driver
    jdbcUrl: jdbc:mysql://127.0.0.1:3306/hmdp_1?useUnicode=true&characterEncoding=UTF-8&serverTimezone=Asia/Shanghai
    username: root
    password: root
    hikari:
      minimum-idle: 5
      maximum-pool-size: 20
      connection-timeout: 30000
  ds_1_read:
    dataSourceClassName: com.zaxxer.hikari.HikariDataSource
    driverClassName: com.mysql.cj.jdbc.Driver
    jdbcUrl: jdbc:mysql://127.0.0.1:3306/hmdp_1?useUnicode=true&characterEncoding=UTF-8&serverTimezone=Asia/Shanghai
    username: root
    password: root
    hikari:
      minimum-idle: 5
      maximum-pool-size: 20
      connection-timeout: 30000

rules:
  # ============================================================
  # 规则一：读写分离
  # 将物理数据源包装为逻辑数据源
  # ds_0 = ds_0_write(写) + ds_0_read(读)
  # ds_1 = ds_1_write(写) + ds_1_read(读)
  #
  # 生产环境中 _write 和 _read 指向不同的 MySQL 实例（主从）
  # 学习项目中指向同一个库，通过日志观察路由行为
  # ============================================================
  - !READWRITE_SPLITTING
    dataSources:
      ds_0:
        writeDataSourceName: ds_0_write
        readDataSourceNames:
          - ds_0_read
        loadBalancerName: round_robin
      ds_1:
        writeDataSourceName: ds_1_write
        readDataSourceNames:
          - ds_1_read
        loadBalancerName: round_robin
    loadBalancers:
      round_robin:
        type: ROUND_ROBIN

  # ============================================================
  # 规则二：分库分表
  # 现在 ds_0 和 ds_1 是读写分离后的逻辑数据源
  # 分库分表在其上层做路由
  # ============================================================
  - !SHARDING
    tables:

      # Phase 1: tb_user — MOD分片
      tb_user:
        actualDataNodes: ds_${0..1}.tb_user_${0..1}
        databaseStrategy:
          standard:
            shardingColumn: id
            shardingAlgorithmName: database_user_mod
        tableStrategy:
          standard:
            shardingColumn: id
            shardingAlgorithmName: table_user_inline

      # Phase 2: tb_user_phone — HASH_MOD分片
      tb_user_phone:
        actualDataNodes: ds_${0..1}.tb_user_phone_${0..1}
        databaseStrategy:
          standard:
            shardingColumn: phone
            shardingAlgorithmName: database_phone_hash_mod
        tableStrategy:
          standard:
            shardingColumn: phone
            shardingAlgorithmName: table_phone_inline

      # Phase 3a: tb_voucher — MOD分片
      tb_voucher:
        actualDataNodes: ds_${0..1}.tb_voucher_${0..1}
        databaseStrategy:
          standard:
            shardingColumn: id
            shardingAlgorithmName: database_voucher_mod
        tableStrategy:
          standard:
            shardingColumn: id
            shardingAlgorithmName: table_voucher_inline

      # Phase 3b: tb_seckill_voucher — INLINE(intdiv)分片
      tb_seckill_voucher:
        actualDataNodes: ds_${0..1}.tb_seckill_voucher_${0..1}
        databaseStrategy:
          standard:
            shardingColumn: voucher_id
            shardingAlgorithmName: database_seckill_mod
        tableStrategy:
          standard:
            shardingColumn: voucher_id
            shardingAlgorithmName: table_seckill_inline

      # Phase 4: tb_voucher_order — 双分片键
      tb_voucher_order:
        actualDataNodes: ds_${0..1}.tb_voucher_order_${0..1}
        databaseStrategy:
          standard:
            shardingColumn: user_id
            shardingAlgorithmName: database_order_mod
        tableStrategy:
          standard:
            shardingColumn: voucher_id
            shardingAlgorithmName: table_order_mod

      # Phase 6: tb_config — 不分片，演示读写分离
      # 路由到 ds_0 逻辑数据源，ds_0 会根据SQL类型路由到 _write 或 _read
      tb_config:
        actualDataNodes: ds_0.tb_config

      # Phase 7: tb_voucher_detail — 与 tb_voucher 相同分片策略
      # 配置为绑定表后，JOIN tb_voucher ON id 只路由到同一分片
      tb_voucher_detail:
        actualDataNodes: ds_${0..1}.tb_voucher_detail_${0..1}
        databaseStrategy:
          standard:
            shardingColumn: id
            shardingAlgorithmName: database_voucher_mod
        tableStrategy:
          standard:
            shardingColumn: id
            shardingAlgorithmName: table_voucher_detail_inline

    # ========== Phase 5: 广播表 ==========
    broadcastTables:
      - tb_shop

    # ========== Phase 7: 绑定表 ==========
    # tb_voucher 和 tb_voucher_detail 有相同的分片策略（id MOD 2）
    # 配置为绑定表后：
    #   不配置:  JOIN 会做笛卡尔积（2×2=4条SQL）
    #   配置后:  JOIN 只路由到同一分片（1条SQL）
    bindingTables:
      - tb_voucher, tb_voucher_detail

    # ========== 分片算法 ==========
    shardingAlgorithms:
      # Phase 1: tb_user
      database_user_mod:
        type: MOD
        props:
          sharding-count: 2
      table_user_inline:
        type: INLINE
        props:
          algorithm-expression: tb_user_${id % 2}

      # Phase 2: tb_user_phone
      database_phone_hash_mod:
        type: HASH_MOD
        props:
          sharding-count: 2
      table_phone_inline:
        type: INLINE
        props:
          algorithm-expression: tb_user_phone_${Math.abs(phone.hashCode()) % 2}

      # Phase 3a: tb_voucher（Phase 7 绑定表也复用此算法）
      database_voucher_mod:
        type: MOD
        props:
          sharding-count: 2
      table_voucher_inline:
        type: INLINE
        props:
          algorithm-expression: tb_voucher_${id % 2}
      table_voucher_detail_inline:
        type: INLINE
        props:
          algorithm-expression: tb_voucher_detail_${id % 2}

      # Phase 3b: tb_seckill_voucher
      database_seckill_mod:
        type: MOD
        props:
          sharding-count: 2
      table_seckill_inline:
        type: INLINE
        props:
          algorithm-expression: tb_seckill_voucher_${(voucher_id.intdiv(2)) % 2}

      # Phase 4: tb_voucher_order
      database_order_mod:
        type: MOD
        props:
          sharding-count: 2
      table_order_mod:
        type: MOD
        props:
          sharding-count: 2

# 全局属性
props:
  sql-show: true
```

---

## 3. 新增 Java 文件（6个）

### 3.1 Config 实体 + Mapper + Controller

```java
package com.study.sharding.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;
import java.time.LocalDateTime;

/**
 * Phase 6: 读写分离演示表
 * 不分片，始终路由到 ds_0
 * ds_0 是读写分离逻辑数据源 → 写走 ds_0_write，读走 ds_0_read
 */
@Data
@TableName("tb_config")
public class Config {
    @TableId(type = IdType.AUTO)
    private Long id;
    private String configKey;
    private String configVal;
    private String remark;
    private LocalDateTime createTime;
    private LocalDateTime updateTime;
}
```

```java
package com.study.sharding.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.study.sharding.entity.Config;

public interface ConfigMapper extends BaseMapper<Config> {
}
```

```java
package com.study.sharding.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.study.sharding.common.R;
import com.study.sharding.entity.Config;
import com.study.sharding.mapper.ConfigMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;
import java.util.List;

/**
 * Phase 6: 读写分离演示
 *
 * 观察控制台日志：
 *   INSERT → Actual SQL: ds_0_write ::: INSERT INTO tb_config ...
 *   SELECT → Actual SQL: ds_0_read  ::: SELECT ... FROM tb_config ...
 *
 * 学习要点：
 *   1. 写操作路由到 write 数据源（主库）
 *   2. 读操作路由到 read 数据源（从库）
 *   3. 如果配置了多个 read 数据源，轮询分配（ROUND_ROBIN）
 *   4. 生产环境中 write 和 read 指向不同的 MySQL 实例
 */
@RestController
@RequestMapping("/api/config")
public class ConfigController {

    @Autowired
    private ConfigMapper configMapper;

    /** 写操作 → 路由到 ds_0_write */
    @PostMapping
    public R<Config> create(@RequestBody Config config) {
        configMapper.insert(config);
        return R.ok(config);
    }

    /** 读操作 → 路由到 ds_0_read */
    @GetMapping("/{id}")
    public R<Config> getById(@PathVariable Long id) {
        return R.ok(configMapper.selectById(id));
    }

    /** 读操作 → 路由到 ds_0_read */
    @GetMapping("/key/{key}")
    public R<Config> getByKey(@PathVariable String key) {
        Config one = configMapper.selectOne(
                new QueryWrapper<Config>().eq("config_key", key));
        return R.ok(one);
    }

    /** 读操作 → 路由到 ds_0_read */
    @GetMapping
    public R<List<Config>> list() {
        return R.ok(configMapper.selectList(null));
    }

    /** 写操作 → 路由到 ds_0_write */
    @PutMapping
    public R<Config> update(@RequestBody Config config) {
        configMapper.updateById(config);
        return R.ok(config);
    }
}
```

### 3.2 VoucherDetail 实体 + Mapper + Controller

```java
package com.study.sharding.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;
import java.time.LocalDateTime;

/**
 * Phase 7: 绑定表演示
 * 与 tb_voucher 有相同的分片策略（id MOD 2）
 * 配置为绑定表后，两表 JOIN 只路由到同一分片
 */
@Data
@TableName("tb_voucher_detail")
public class VoucherDetail {
    @TableId(type = IdType.ASSIGN_ID)
    private Long id;
    private Long voucherId;
    private String description;
    private String usageNotes;
    private LocalDateTime createTime;
    private LocalDateTime updateTime;
}
```

```java
package com.study.sharding.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.study.sharding.entity.VoucherDetail;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import java.util.List;
import java.util.Map;

public interface VoucherDetailMapper extends BaseMapper<VoucherDetail> {

    /**
     * 跨表 JOIN 查询：tb_voucher + tb_voucher_detail
     * 用于演示绑定表优化效果
     */
    @Select("SELECT v.id, v.title, v.pay_value, d.description, d.usage_notes " +
            "FROM tb_voucher v " +
            "JOIN tb_voucher_detail d ON v.id = d.voucher_id " +
            "WHERE v.id = #{voucherId}")
    List<Map<String, Object>> joinQuery(@Param("voucherId") Long voucherId);

    /**
     * 不带分片键的跨表 JOIN（全库扫描）
     * 对比精确路由和全库扫描的性能差异
     */
    @Select("SELECT v.id, v.title, d.description " +
            "FROM tb_voucher v " +
            "JOIN tb_voucher_detail d ON v.id = d.voucher_id")
    List<Map<String, Object>> joinQueryAll();
}
```

```java
package com.study.sharding.controller;

import com.study.sharding.common.R;
import com.study.sharding.entity.VoucherDetail;
import com.study.sharding.mapper.VoucherDetailMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.Map;

/**
 * Phase 7: 绑定表演示
 *
 * tb_voucher 和 tb_voucher_detail 都按 id MOD 2 分片
 * 配置为 bindingTables 后：
 *
 *   带 id 的 JOIN 查询：
 *     不配置绑定表: 4条SQL（笛卡尔积，2表×2分片）
 *     配置绑定表后: 1条SQL（精确路由到同一分片）
 *
 *   不带 id 的 JOIN 查询：
 *     无论是否绑定: 都是4条SQL（必须全库扫描）
 *
 * 这就是绑定表的价值：避免 JOIN 时的笛卡尔积
 */
@RestController
@RequestMapping("/api/voucher-detail")
public class VoucherDetailController {

    @Autowired
    private VoucherDetailMapper voucherDetailMapper;

    /** 创建优惠券详情 */
    @PostMapping
    public R<VoucherDetail> create(@RequestBody VoucherDetail detail) {
        voucherDetailMapper.insert(detail);
        return R.ok(detail);
    }

    /** 按ID查询 */
    @GetMapping("/{id}")
    public R<VoucherDetail> getById(@PathVariable Long id) {
        return R.ok(voucherDetailMapper.selectById(id));
    }

    /** 查询全部 */
    @GetMapping
    public R<List<VoucherDetail>> list() {
        return R.ok(voucherDetailMapper.selectList(null));
    }

    /**
     * 跨表 JOIN 查询（精确路由）
     * 观察日志中实际执行了几条SQL
     * 绑定表配置后只执行1条SQL
     */
    @GetMapping("/join/{voucherId}")
    public R<List<Map<String, Object>>> joinQuery(@PathVariable Long voucherId) {
        return R.ok(voucherDetailMapper.joinQuery(voucherId));
    }

    /**
     * 跨表 JOIN 查询（全库扫描）
     * 没有分片键，无论是否绑定都会扫描所有分片
     */
    @GetMapping("/join-all")
    public R<List<Map<String, Object>>> joinQueryAll() {
        return R.ok(voucherDetailMapper.joinQueryAll());
    }
}
```

---

## 4. 完整替换 index.html

```html
<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>ShardingJDBC 分库分表学习平台</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link href="https://fonts.googleapis.com/css2?family=DM+Mono:wght@300;400;500&family=DM+Sans:wght@400;500;600;700&display=swap" rel="stylesheet">
    <style>
        :root {
            --bg: #0f1117;
            --surface: #1a1d28;
            --surface-2: #232736;
            --border: #2e3348;
            --accent: #22c55e;
            --accent-dim: #16a34a;
            --accent-bg: rgba(34,197,94,0.08);
            --text: #e2e8f0;
            --text-muted: #64748b;
            --text-dim: #475569;
            --danger: #ef4444;
            --warn: #f59e0b;
            --info: #3b82f6;
            --purple: #a78bfa;
            --font-body: 'DM Sans', system-ui, sans-serif;
            --font-mono: 'DM Mono', 'Courier New', monospace;
            --radius: 8px;
        }

        * { margin: 0; padding: 0; box-sizing: border-box; }

        body {
            font-family: var(--font-body);
            background: var(--bg);
            color: var(--text);
            display: flex;
            min-height: 100vh;
        }

        nav {
            width: 280px;
            background: var(--surface);
            border-right: 1px solid var(--border);
            padding: 24px 0;
            flex-shrink: 0;
            position: sticky;
            top: 0;
            height: 100vh;
            overflow-y: auto;
        }

        nav h1 {
            font-size: 15px;
            font-weight: 700;
            padding: 0 20px 20px;
            border-bottom: 1px solid var(--border);
            margin-bottom: 8px;
            letter-spacing: 0.5px;
            color: var(--accent);
        }
        nav h1 span { color: var(--text-muted); font-weight: 400; font-size: 12px; display: block; margin-top: 4px; }

        .nav-group {
            padding: 8px 20px 4px;
            font-size: 10px;
            font-weight: 600;
            text-transform: uppercase;
            letter-spacing: 1px;
            color: var(--text-dim);
        }

        .nav-item {
            display: block;
            padding: 9px 20px;
            font-size: 13px;
            color: var(--text-muted);
            cursor: pointer;
            border-left: 3px solid transparent;
            transition: all 0.15s ease;
        }
        .nav-item:hover { color: var(--text); background: var(--surface-2); }
        .nav-item.active { color: var(--accent); border-left-color: var(--accent); background: var(--accent-bg); }
        .nav-item .tag {
            display: inline-block;
            font-size: 10px;
            font-family: var(--font-mono);
            padding: 1px 6px;
            border-radius: 3px;
            background: var(--surface-2);
            color: var(--text-dim);
            margin-left: 6px;
            vertical-align: middle;
        }
        .nav-item.active .tag { background: rgba(34,197,94,0.15); color: var(--accent); }
        .nav-item .tag.new { background: rgba(167,139,250,0.15); color: var(--purple); }
        .nav-item.active .tag.new { background: rgba(167,139,250,0.2); color: var(--purple); }

        main { flex: 1; padding: 32px 40px; max-width: 960px; }

        .section { display: none; animation: fadeIn 0.3s ease; }
        .section.active { display: block; }
        @keyframes fadeIn { from { opacity: 0; transform: translateY(8px); } to { opacity: 1; transform: translateY(0); } }

        h2 { font-size: 22px; font-weight: 700; margin-bottom: 8px; }
        h2 .phase { color: var(--accent); font-family: var(--font-mono); font-size: 14px; }

        .desc {
            font-size: 14px;
            color: var(--text-muted);
            line-height: 1.7;
            margin-bottom: 24px;
            padding: 16px;
            background: var(--surface);
            border-radius: var(--radius);
            border-left: 3px solid var(--accent);
        }
        .desc code {
            font-family: var(--font-mono);
            font-size: 12px;
            background: var(--surface-2);
            padding: 2px 6px;
            border-radius: 3px;
            color: var(--accent);
        }

        .card {
            background: var(--surface);
            border: 1px solid var(--border);
            border-radius: var(--radius);
            padding: 20px;
            margin-bottom: 20px;
        }
        .card h3 { font-size: 14px; font-weight: 600; margin-bottom: 14px; color: var(--text); }

        .form-row { display: flex; gap: 10px; flex-wrap: wrap; margin-bottom: 12px; }

        input, button, select {
            font-family: var(--font-mono);
            font-size: 13px;
            padding: 8px 12px;
            border-radius: var(--radius);
            border: 1px solid var(--border);
            background: var(--bg);
            color: var(--text);
            outline: none;
            transition: border-color 0.15s;
        }
        input:focus { border-color: var(--accent); }
        input::placeholder { color: var(--text-dim); }

        button {
            background: var(--accent);
            color: #000;
            font-weight: 600;
            cursor: pointer;
            border: none;
            padding: 8px 18px;
            transition: background 0.15s;
        }
        button:hover { background: var(--accent-dim); }
        button.secondary { background: var(--surface-2); color: var(--text-muted); }
        button.secondary:hover { background: var(--border); color: var(--text); }

        .result-box {
            background: var(--bg);
            border: 1px solid var(--border);
            border-radius: var(--radius);
            padding: 14px;
            font-family: var(--font-mono);
            font-size: 12px;
            line-height: 1.6;
            white-space: pre-wrap;
            word-break: break-all;
            max-height: 400px;
            overflow-y: auto;
            color: var(--text-muted);
            min-height: 40px;
        }
        .result-box .ok { color: var(--accent); }
        .result-box .err { color: var(--danger); }

        .log-line {
            font-family: var(--font-mono);
            font-size: 12px;
            padding: 6px 0;
            border-bottom: 1px solid var(--border);
            color: var(--text-muted);
        }
        .log-line:last-child { border-bottom: none; }

        .tip {
            font-size: 12px;
            color: var(--warn);
            margin-top: 10px;
            margin-bottom: 20px;
            padding: 10px 14px;
            background: rgba(245,158,11,0.06);
            border-radius: var(--radius);
            border-left: 3px solid var(--warn);
        }

        .btn-group { display: flex; gap: 8px; margin-top: 6px; }

        .highlight-box {
            font-size: 12px;
            color: var(--purple);
            padding: 12px 14px;
            background: rgba(167,139,250,0.06);
            border-radius: var(--radius);
            border-left: 3px solid var(--purple);
            margin-bottom: 20px;
        }
        .highlight-box code {
            font-family: var(--font-mono);
            background: var(--surface-2);
            padding: 2px 6px;
            border-radius: 3px;
        }
    </style>
</head>
<body>
<nav>
    <h1>ShardingJDBC<span>分库分表学习平台 v2.0</span></h1>

    <div class="nav-group">分库分表</div>
    <div class="nav-item active" onclick="switchTab('overview')">项目概览</div>
    <div class="nav-item" onclick="switchTab('user')">tb_user <span class="tag">MOD</span></div>
    <div class="nav-item" onclick="switchTab('phone')">tb_user_phone <span class="tag">HASH_MOD</span></div>
    <div class="nav-item" onclick="switchTab('voucher')">tb_voucher <span class="tag">MOD</span></div>
    <div class="nav-item" onclick="switchTab('seckill')">tb_seckill_voucher <span class="tag">INLINE</span></div>
    <div class="nav-item" onclick="switchTab('order')">tb_voucher_order <span class="tag">双分片键</span></div>
    <div class="nav-item" onclick="switchTab('shop')">tb_shop <span class="tag">广播表</span></div>

    <div class="nav-group">进阶特性</div>
    <div class="nav-item" onclick="switchTab('rw')">tb_config <span class="tag new">读写分离</span></div>
    <div class="nav-item" onclick="switchTab('binding')">tb_voucher + detail <span class="tag new">绑定表</span></div>
</nav>

<main>
    <!-- ==================== 概览 ==================== -->
    <div id="sec-overview" class="section active">
        <h2>ShardingJDBC 分库分表学习 <span class="phase">v2.0</span></h2>
        <div class="desc">
            本项目使用 <code>ShardingSphere JDBC 5.3.2</code> 实现 2 库 2 表 的分库分表架构，并叠加了<strong>读写分离</strong>和<strong>绑定表</strong>两大进阶特性。<br><br>
            <strong>架构层级：</strong><br>
            物理数据源(<code>ds_X_write</code> / <code>ds_X_read</code>)<br>
            &nbsp;&nbsp;→ 读写分离(<code>!READWRITE_SPLITTING</code> → 逻辑数据源 <code>ds_X</code>)<br>
            &nbsp;&nbsp;&nbsp;&nbsp;→ 分库分表(<code>!SHARDING</code> → 逻辑表路由到物理表)<br><br>
            规则是<strong>自底向上叠加</strong>的：ShardingJDBC 先做分库分表路由，再做读写分离路由。
        </div>
        <div class="card">
            <h3>学习路径总览</h3>
            <div class="log-line"><strong style="color:var(--text)">Phase 1</strong> — tb_user: id % 2 分库分表（最基础）</div>
            <div class="log-line"><strong style="color:var(--text)">Phase 2</strong> — tb_user_phone: hashCode(phone) % 2（字符串分片键）</div>
            <div class="log-line"><strong style="color:var(--text)">Phase 3a</strong> — tb_voucher: id % 2（与Phase 1对比）</div>
            <div class="log-line"><strong style="color:var(--text)">Phase 3b</strong> — tb_seckill_voucher: intdiv(2) % 2（连续ID分组）</div>
            <div class="log-line"><strong style="color:var(--text)">Phase 4</strong> — tb_voucher_order: user_id分库 + voucher_id分表（双分片键）</div>
            <div class="log-line"><strong style="color:var(--text)">Phase 5</strong> — tb_shop: 广播表（不分片，全库同步）</div>
            <div class="log-line"><strong style="color:var(--purple)">Phase 6</strong> — tb_config: 读写分离（写→主库，读→从库）</div>
            <div class="log-line"><strong style="color:var(--purple)">Phase 7</strong> — tb_voucher + detail: 绑定表（JOIN不产生笛卡尔积）</div>
        </div>
    </div>

    <!-- ==================== Phase 1: User ==================== -->
    <div id="sec-user" class="section">
        <h2>tb_user <span class="phase">Phase 1 — MOD分片</span></h2>
        <div class="desc">
            分片键: <code>id</code>，路由: <code>ds_${id % 2}</code> . <code>tb_user_${id % 2}</code><br>
            偶数ID → ds_0.tb_user_0，奇数ID → ds_1.tb_user_1。<br>
            同时观察：写操作走 <code>ds_X_write</code>，读操作走 <code>ds_X_read</code>。
        </div>
        <div class="card">
            <h3>创建用户</h3>
            <div class="form-row">
                <input id="u-phone" placeholder="手机号" style="width:160px">
                <input id="u-name" placeholder="昵称" style="width:120px">
                <button onclick="createUser()">插入</button>
            </div>
        </div>
        <div class="card">
            <h3>按 ID 查询（精确路由）</h3>
            <div class="form-row">
                <input id="u-id" placeholder="用户ID" style="width:240px">
                <button onclick="queryUser()">查询</button>
            </div>
        </div>
        <div class="card">
            <h3>查询全部（全库扫描）</h3>
            <div class="btn-group"><button class="secondary" onclick="listUsers()">查询全部</button></div>
        </div>
        <div class="card"><h3>结果</h3><div id="user-result" class="result-box">等待操作...</div></div>
    </div>

    <!-- ==================== Phase 2: Phone ==================== -->
    <div id="sec-phone" class="section">
        <h2>tb_user_phone <span class="phase">Phase 2 — HASH_MOD分片</span></h2>
        <div class="desc">
            分片键: <code>phone</code>（字符串）。库: <code>HASH_MOD(phone)</code>，表: <code>Math.abs(phone.hashCode()) % 2</code><br>
            相同手机号一定路由到同一分片。不同手机号的hashCode可能相同。
        </div>
        <div class="card">
            <h3>创建手机号记录</h3>
            <div class="form-row">
                <input id="p-phone" placeholder="手机号" style="width:160px">
                <input id="p-uid" placeholder="关联用户ID" style="width:200px">
                <button onclick="createPhone()">插入</button>
            </div>
        </div>
        <div class="card">
            <h3>按手机号查询</h3>
            <div class="form-row">
                <input id="p-query" placeholder="手机号" style="width:160px">
                <button onclick="queryPhone()">查询</button>
            </div>
        </div>
        <div class="card">
            <h3>查询全部</h3>
            <div class="btn-group"><button class="secondary" onclick="listPhones()">查询全部</button></div>
        </div>
        <div class="card"><h3>结果</h3><div id="phone-result" class="result-box">等待操作...</div></div>
    </div>

    <!-- ==================== Phase 3a: Voucher ==================== -->
    <div id="sec-voucher" class="section">
        <h2>tb_voucher <span class="phase">Phase 3a — MOD分片</span></h2>
        <div class="desc">
            分片键: <code>id</code>，与 tb_user 策略相同。学习"分片算法可复用"的概念。<br>
            为 Phase 7 绑定表做数据准备，请插入几条数据。
        </div>
        <div class="card">
            <h3>创建优惠券</h3>
            <div class="form-row">
                <input id="v-shop" placeholder="商铺ID" style="width:100px">
                <input id="v-title" placeholder="标题" style="width:200px">
                <input id="v-pay" placeholder="支付金额(分)" style="width:120px">
                <button onclick="createVoucher()">插入</button>
            </div>
        </div>
        <div class="card">
            <h3>按 ID 查询</h3>
            <div class="form-row">
                <input id="v-id" placeholder="优惠券ID" style="width:240px">
                <button onclick="queryVoucher()">查询</button>
            </div>
        </div>
        <div class="card">
            <h3>查询全部</h3>
            <div class="btn-group"><button class="secondary" onclick="listVouchers()">查询全部</button></div>
        </div>
        <div class="card"><h3>结果</h3><div id="voucher-result" class="result-box">等待操作...</div></div>
    </div>

    <!-- ==================== Phase 3b: Seckill ==================== -->
    <div id="sec-seckill" class="section">
        <h2>tb_seckill_voucher <span class="phase">Phase 3b — INLINE(intdiv)分片</span></h2>
        <div class="desc">
            分片键: <code>voucher_id</code>，路由: <code>(voucher_id.intdiv(2)) % 2</code><br>
            连续ID两两分组: id=1→表0, id=2→表1, id=3→表1, id=4→表0...
        </div>
        <div class="card">
            <h3>创建秒杀优惠券</h3>
            <div class="form-row">
                <input id="sv-vid" placeholder="关联优惠券ID" style="width:160px">
                <input id="sv-stock" placeholder="库存" style="width:100px">
                <button onclick="createSeckill()">插入</button>
            </div>
        </div>
        <div class="card">
            <h3>按 voucher_id 查询</h3>
            <div class="form-row">
                <input id="sv-query" placeholder="voucher_id" style="width:200px">
                <button onclick="querySeckill()">查询</button>
            </div>
        </div>
        <div class="card">
            <h3>查询全部</h3>
            <div class="btn-group"><button class="secondary" onclick="listSeckills()">查询全部</button></div>
        </div>
        <div class="card"><h3>结果</h3><div id="seckill-result" class="result-box">等待操作...</div></div>
    </div>

    <!-- ==================== Phase 4: Order ==================== -->
    <div id="sec-order" class="section">
        <h2>tb_voucher_order <span class="phase">Phase 4 — 双分片键</span></h2>
        <div class="desc">
            库键: <code>user_id</code>（% 2 → 哪个库），表键: <code>voucher_id</code>（% 2 → 哪张表）<br>
            三种查询方式的SQL条数完全不同，这是最重要的学习点之一。
        </div>
        <div class="card">
            <h3>创建订单</h3>
            <div class="form-row">
                <input id="o-uid" placeholder="用户ID" style="width:200px">
                <input id="o-vid" placeholder="优惠券ID" style="width:200px">
                <button onclick="createOrder()">插入</button>
            </div>
        </div>
        <div class="card">
            <h3>精确查询（最优：双键齐备 → 1条SQL）</h3>
            <div class="form-row">
                <input id="o-quid" placeholder="用户ID" style="width:200px">
                <input id="o-qvid" placeholder="优惠券ID" style="width:200px">
                <button onclick="queryOrderExact()">精确查询</button>
            </div>
        </div>
        <div class="card">
            <h3>按 userId 查询（仅库路由 → 2条SQL）</h3>
            <div class="form-row">
                <input id="o-quid2" placeholder="用户ID" style="width:200px">
                <button onclick="queryOrderByUser()">查询</button>
            </div>
        </div>
        <div class="card">
            <h3>查询全部（全库扫描 → 4条SQL）</h3>
            <div class="btn-group"><button class="secondary" onclick="listOrders()">查询全部</button></div>
        </div>
        <div class="card"><h3>结果</h3><div id="order-result" class="result-box">等待操作...</div></div>
    </div>

    <!-- ==================== Phase 5: Shop ==================== -->
    <div id="sec-shop" class="section">
        <h2>tb_shop <span class="phase">Phase 5 — 广播表</span></h2>
        <div class="desc">
            不分片，INSERT/UPDATE/DELETE 自动同步到所有数据源。SELECT 只从一个源读取。
        </div>
        <div class="card">
            <h3>创建商铺（INSERT 会广播到 ds_0 和 ds_1）</h3>
            <div class="form-row">
                <input id="s-name" placeholder="商铺名称" style="width:160px">
                <input id="s-addr" placeholder="地址" style="width:200px">
                <input id="s-price" placeholder="均价" style="width:100px">
                <button onclick="createShop()">插入</button>
            </div>
        </div>
        <div class="card">
            <h3>按 ID 查询（只从一个源读取）</h3>
            <div class="form-row">
                <input id="s-id" placeholder="商铺ID" style="width:240px">
                <button onclick="queryShop()">查询</button>
            </div>
        </div>
        <div class="card">
            <h3>查询全部</h3>
            <div class="btn-group"><button class="secondary" onclick="listShops()">查询全部</button></div>
        </div>
        <div class="card"><h3>结果</h3><div id="shop-result" class="result-box">等待操作...</div></div>
    </div>

    <!-- ==================== Phase 6: Read-Write Splitting ==================== -->
    <div id="sec-rw" class="section">
        <h2>tb_config <span class="phase">Phase 6 — 读写分离</span></h2>
        <div class="desc">
            <strong>读写分离</strong>是生产环境的标配架构：主库处理写操作，从库处理读操作，分散数据库压力。<br><br>
            本项目的架构层级：<br>
            <code>物理数据源</code>(ds_0_write, ds_0_read) → <code>读写分离</code>(合并为逻辑ds_0) → <code>分库分表</code>(路由到物理表)<br><br>
            <code>tb_config</code> 是一张<strong>不分片</strong>的表，始终路由到 <code>ds_0</code>。
            由于 <code>ds_0</code> 是读写分离逻辑数据源：<br>
            - <code>INSERT/UPDATE/DELETE</code> → 路由到 <code>ds_0_write</code>（主库）<br>
            - <code>SELECT</code> → 路由到 <code>ds_0_read</code>（从库）<br><br>
            学习项目中两个源指向同一物理库，但路由行为通过日志清晰可见。
        </div>
        <div class="card">
            <h3>创建配置（写操作 → ds_0_write）</h3>
            <div class="form-row">
                <input id="c-key" placeholder="配置键" style="width:180px">
                <input id="c-val" placeholder="配置值" style="width:200px">
                <input id="c-remark" placeholder="备注" style="width:160px">
                <button onclick="createConfig()">插入</button>
            </div>
        </div>
        <div class="card">
            <h3>按 ID 查询（读操作 → ds_0_read）</h3>
            <div class="form-row">
                <input id="c-id" placeholder="配置ID" style="width:240px">
                <button onclick="queryConfigById()">查询</button>
            </div>
        </div>
        <div class="card">
            <h3>按 Key 查询（读操作 → ds_0_read）</h3>
            <div class="form-row">
                <input id="c-key2" placeholder="配置键" style="width:180px">
                <button onclick="queryConfigByKey()">查询</button>
            </div>
        </div>
        <div class="card">
            <h3>查询全部（读操作 → ds_0_read）</h3>
            <div class="btn-group"><button class="secondary" onclick="listConfigs()">查询全部</button></div>
        </div>
        <div class="card"><h3>结果</h3><div id="config-result" class="result-box">等待操作...</div></div>
        <div class="tip">
            核心观察：INSERT 日志中数据源名称包含 <code>write</code>，SELECT 日志中包含 <code>read</code>。
            生产环境中这两个数据源指向不同的 MySQL 实例（主从），读请求不会打到主库。
        </div>
    </div>

    <!-- ==================== Phase 7: Binding Tables ==================== -->
    <div id="sec-binding" class="section">
        <h2>tb_voucher + tb_voucher_detail <span class="phase">Phase 7 — 绑定表</span></h2>
        <div class="desc">
            <strong>绑定表(Binding Table)</strong>解决的是分片表之间 JOIN 的性能问题。<br><br>
            <strong>问题：</strong>两张分片表做 JOIN 时，如果 ShardingJDBC 不知道它们有相同的分片策略，
            会做笛卡尔积 —— 2库2表的每张表都要和其他每张表 JOIN 一次。<br><br>
            <strong>解决：</strong>将分片策略相同的表声明为绑定表，JOIN 时只路由到同一分片。<br><br>
            本例中 <code>tb_voucher</code> 和 <code>tb_voucher_detail</code> 都按 <code>id % 2</code> 分片。<br><br>
            <strong>对比效果：</strong><br>
            - 不配置绑定表 + 带分片键JOIN → <strong>4条SQL</strong>（笛卡尔积）<br>
            - 配置绑定表 + 带分片键JOIN → <strong>1条SQL</strong>（精确路由）<br>
            - 无论是否绑定 + 不带分片键JOIN → <strong>4条SQL</strong>（必须全库扫描）
        </div>
        <div class="highlight-box">
            配置方式（shardingsphere.yml）：<br>
            <code>bindingTables:</code><br>
            &nbsp;&nbsp;<code>- tb_voucher, tb_voucher_detail</code><br><br>
            两张表必须使用<strong>相同的分片算法</strong>（相同类型、相同分片数），否则路由结果不一致，数据会错乱。
        </div>
        <div class="card">
            <h3>准备数据 — 先创建优惠券</h3>
            <div class="form-row">
                <input id="bd-vid" placeholder="优惠券ID(自定义)" style="width:160px">
                <input id="bd-title" placeholder="标题" style="width:200px">
                <input id="bd-desc" placeholder="详情描述" style="width:200px">
                <button onclick="createVoucherAndDetail()">同时创建优惠券+详情</button>
            </div>
            <div class="tip">优惠券ID建议用大数字如 1001、1002 方便记忆。创建时会同时插入 tb_voucher 和 tb_voucher_detail。</div>
        </div>
        <div class="card">
            <h3>跨表 JOIN 查询（带分片键 → 绑定表生效）</h3>
            <div class="form-row">
                <input id="bd-jid" placeholder="优惠券ID" style="width:200px">
                <button onclick="joinQuery()">JOIN 查询</button>
            </div>
            <div class="tip">观察日志中 Actual SQL 的条数。绑定表配置后应该只有 1 条 SQL。</div>
        </div>
        <div class="card">
            <h3>跨表 JOIN 全量查询（不带分片键 → 绑定表无法生效）</h3>
            <div class="btn-group"><button class="secondary" onclick="joinQueryAll()">JOIN 全量查询</button></div>
            <div class="tip">没有分片键，无论是否绑定都必须全库扫描。预期 4 条 SQL。</div>
        </div>
        <div class="card">
            <h3>查询详情</h3>
            <div class="form-row">
                <input id="bd-did" placeholder="详情ID" style="width:200px">
                <button class="secondary" onclick="queryDetailById()">查询详情</button>
                <button class="secondary" onclick="listDetails()">查询全部详情</button>
            </div>
        </div>
        <div class="card"><h3>结果</h3><div id="binding-result" class="result-box">等待操作...</div></div>
    </div>
</main>

<script>
    function switchTab(name) {
        document.querySelectorAll('.section').forEach(s => s.classList.remove('active'));
        document.querySelectorAll('.nav-item').forEach(n => n.classList.remove('active'));
        document.getElementById('sec-' + name).classList.add('active');
        if(event && event.target) event.target.closest('.nav-item').classList.add('active');
    }

    async function api(method, url, body) {
        const opts = { method, headers: { 'Content-Type': 'application/json' } };
        if (body) opts.body = JSON.stringify(body);
        const res = await fetch(url, opts);
        return await res.json();
    }

    function show(elId, data) {
        document.getElementById(elId).innerHTML = '<span class="ok">' + JSON.stringify(data, null, 2) + '</span>';
    }
    function err(elId, msg) {
        document.getElementById(elId).innerHTML = '<span class="err">' + msg + '</span>';
    }

    // Phase 1
    async function createUser() {
        try { show('user-result', await api('POST','/api/user',{phone:document.getElementById('u-phone').value,nickName:document.getElementById('u-name').value})); }
        catch(e) { err('user-result',e.message); }
    }
    async function queryUser() {
        try { show('user-result', await api('GET','/api/user/'+document.getElementById('u-id').value)); }
        catch(e) { err('user-result',e.message); }
    }
    async function listUsers() {
        try { show('user-result', await api('GET','/api/user')); }
        catch(e) { err('user-result',e.message); }
    }

    // Phase 2
    async function createPhone() {
        try { show('phone-result', await api('POST','/api/user-phone',{phone:document.getElementById('p-phone').value,userId:document.getElementById('p-uid').value})); }
        catch(e) { err('phone-result',e.message); }
    }
    async function queryPhone() {
        try { show('phone-result', await api('GET','/api/user-phone/phone/'+document.getElementById('p-query').value)); }
        catch(e) { err('phone-result',e.message); }
    }
    async function listPhones() {
        try { show('phone-result', await api('GET','/api/user-phone')); }
        catch(e) { err('phone-result',e.message); }
    }

    // Phase 3a
    async function createVoucher() {
        try { show('voucher-result', await api('POST','/api/voucher',{shopId:Number(document.getElementById('v-shop').value),title:document.getElementById('v-title').value,payValue:Number(document.getElementById('v-pay').value),actualValue:Number(document.getElementById('v-pay').value)-100,type:1,status:1})); }
        catch(e) { err('voucher-result',e.message); }
    }
    async function queryVoucher() {
        try { show('voucher-result', await api('GET','/api/voucher/'+document.getElementById('v-id').value)); }
        catch(e) { err('voucher-result',e.message); }
    }
    async function listVouchers() {
        try { show('voucher-result', await api('GET','/api/voucher')); }
        catch(e) { err('voucher-result',e.message); }
    }

    // Phase 3b
    async function createSeckill() {
        try { show('seckill-result', await api('POST','/api/seckill-voucher',{voucherId:Number(document.getElementById('sv-vid').value),initStock:Number(document.getElementById('sv-stock').value),stock:Number(document.getElementById('sv-stock').value)})); }
        catch(e) { err('seckill-result',e.message); }
    }
    async function querySeckill() {
        try { show('seckill-result', await api('GET','/api/seckill-voucher/'+document.getElementById('sv-query').value)); }
        catch(e) { err('seckill-result',e.message); }
    }
    async function listSeckills() {
        try { show('seckill-result', await api('GET','/api/seckill-voucher')); }
        catch(e) { err('seckill-result',e.message); }
    }

    // Phase 4
    async function createOrder() {
        try { show('order-result', await api('POST','/api/order',{userId:Number(document.getElementById('o-uid').value),voucherId:Number(document.getElementById('o-vid').value),status:1})); }
        catch(e) { err('order-result',e.message); }
    }
    async function queryOrderExact() {
        try { show('order-result', await api('GET','/api/order/query?userId='+document.getElementById('o-quid').value+'&voucherId='+document.getElementById('o-qvid').value)); }
        catch(e) { err('order-result',e.message); }
    }
    async function queryOrderByUser() {
        try { show('order-result', await api('GET','/api/order/user/'+document.getElementById('o-quid2').value)); }
        catch(e) { err('order-result',e.message); }
    }
    async function listOrders() {
        try { show('order-result', await api('GET','/api/order')); }
        catch(e) { err('order-result',e.message); }
    }

    // Phase 5
    async function createShop() {
        try { show('shop-result', await api('POST','/api/shop',{name:document.getElementById('s-name').value,typeId:1,images:'/img/test.jpg',area:'默认',address:document.getElementById('s-addr').value,x:120.0,y:30.0,avgPrice:Number(document.getElementById('s-price').value),sold:0,comments:0,score:45})); }
        catch(e) { err('shop-result',e.message); }
    }
    async function queryShop() {
        try { show('shop-result', await api('GET','/api/shop/'+document.getElementById('s-id').value)); }
        catch(e) { err('shop-result',e.message); }
    }
    async function listShops() {
        try { show('shop-result', await api('GET','/api/shop')); }
        catch(e) { err('shop-result',e.message); }
    }

    // Phase 6: Read-Write Splitting
    async function createConfig() {
        try { show('config-result', await api('POST','/api/config',{configKey:document.getElementById('c-key').value,configVal:document.getElementById('c-val').value,remark:document.getElementById('c-remark').value})); }
        catch(e) { err('config-result',e.message); }
    }
    async function queryConfigById() {
        try { show('config-result', await api('GET','/api/config/'+document.getElementById('c-id').value)); }
        catch(e) { err('config-result',e.message); }
    }
    async function queryConfigByKey() {
        try { show('config-result', await api('GET','/api/config/key/'+document.getElementById('c-key2').value)); }
        catch(e) { err('config-result',e.message); }
    }
    async function listConfigs() {
        try { show('config-result', await api('GET','/api/config')); }
        catch(e) { err('config-result',e.message); }
    }

    // Phase 7: Binding Tables
    async function createVoucherAndDetail() {
        try {
            const vid = Number(document.getElementById('bd-vid').value);
            const title = document.getElementById('bd-title').value;
            const desc = document.getElementById('bd-desc').value;
            // 先创建优惠券
            await api('POST','/api/voucher',{id:vid,shopId:1,title:title,payValue:5000,actualValue:4900,type:1,status:1});
            // 再创建详情（与优惠券同ID路由到同一分片）
            const detail = await api('POST','/api/voucher-detail',{id:vid,voucherId:vid,description:desc,usageNotes:'每人限购一张'});
            show('binding-result',{msg:'优惠券和详情创建完成',detail:detail});
        } catch(e) { err('binding-result',e.message); }
    }
    async function joinQuery() {
        try { show('binding-result', await api('GET','/api/voucher-detail/join/'+document.getElementById('bd-jid').value)); }
        catch(e) { err('binding-result',e.message); }
    }
    async function joinQueryAll() {
        try { show('binding-result', await api('GET','/api/voucher-detail/join-all')); }
        catch(e) { err('binding-result',e.message); }
    }
    async function queryDetailById() {
        try { show('binding-result', await api('GET','/api/voucher-detail/'+document.getElementById('bd-did').value)); }
        catch(e) { err('binding-result',e.message); }
    }
    async function listDetails() {
        try { show('binding-result', await api('GET','/api/voucher-detail')); }
        catch(e) { err('binding-result',e.message); }
    }
</script>
</body>
</html>
```

---

## 5. Phase 6 详细学习指南：读写分离

### 原理图

```
                  应用层 SQL
                      │
            ┌─────────┴─────────┐
            │   ShardingJDBC    │
            │                   │
            │  1. 分库分表路由   │  ← 先根据分片键决定去哪个逻辑库
            │     (如果有的话)   │
            │                   │
            │  2. 读写分离路由   │  ← 再根据SQL类型决定去write还是read
            │                   │
            └─────────┬─────────┘
                      │
         ┌────────────┼────────────┐
         │            │            │
    ds_0_write    ds_0_read   ds_1_write / ds_1_read
    (主库)        (从库)       (同理)
```

### 步骤 6.1 — 插入数据并观察日志

在"读写分离"Tab中：
- 配置键填 `app.timeout`
- 配置值填 `30000`
- 备注填 `超时时间(毫秒)`
- 点击"插入"

**观察控制台日志：**
```
Logic SQL: INSERT INTO tb_config ( config_key, config_val, remark ) VALUES ( ?, ?, ? )
Actual SQL: ds_0_write ::: INSERT INTO tb_config ( config_key, config_val, remark ) VALUES ( ?, ?, ? )
```

关键发现：
- 数据源名称是 `ds_0_write`，不是 `ds_0`
- ShardingJDBC 判断这是写操作（INSERT），自动路由到了写数据源
- 因为 `tb_config` 定义为 `actualDataNodes: ds_0.tb_config`，先经过分库分表层确定了 `ds_0`，再经过读写分离层路由到 `ds_0_write`

### 步骤 6.2 — 查询数据并观察日志

按 ID 查询刚插入的数据。

**观察日志：**
```
Logic SQL: SELECT id, config_key, config_val, remark, create_time, update_time 
           FROM tb_config WHERE id = ?
Actual SQL: ds_0_read ::: SELECT id, config_key, config_val, remark, create_time, update_time 
                           FROM tb_config WHERE id = ?
```

关键发现：
- 数据源名称变成了 `ds_0_read`
- ShardingJDBC 判断这是读操作（SELECT），自动路由到了读数据源
- 应用代码完全无感知，不需要任何读写分离逻辑

### 步骤 6.3 — 更新操作验证

在数据库中手动修改一条配置的值，然后在前端查询。

**观察日志：**
- UPDATE → `ds_0_write`
- SELECT → `ds_0_read`

### 步骤 6.4 — 生产环境与学习环境的区别

```
学习环境（当前）：
  ds_0_write → jdbc:mysql://127.0.0.1:3306/hmdp_0  (主库)
  ds_0_read  → jdbc:mysql://127.0.0.1:3306/hmdp_0  (同一个库)

生产环境（真实）：
  ds_0_write → jdbc:mysql://master-host:3306/hmdp_0   (主库)
  ds_0_read  → jdbc:mysql://slave1-host:3306/hmdp_0   (从库1)
               jdbc:mysql://slave2-host:3306/hmdp_0   (从库2)

区别：生产环境有多个真正的从库，读请求通过 ROUND_ROBIN 轮询分配到各从库。
```

### 步骤 6.5 — 验证清单

```
□ INSERT 日志中的数据源名称是否包含 write？
□ SELECT 日志中的数据源名称是否包含 read？
□ UPDATE 日志中的数据源名称是否包含 write？
□ 如果配置多个 read 数据源，SELECT 是否轮询分配？
```

### 步骤 6.6 — 深度练习

```
练习题：

1. 读写分离的本质是什么？
   A. 减少数据量  B. 分散读写压力  C. 数据备份  D. 加密传输

2. 如果从库有延迟（主库刚写入的数据还没同步到从库），
   写入后立即查询可能出现什么问题？
   ShardingJDBC 有没有解决方案？（提示：主从同步延迟，强制走主库）

3. 如果一个事务中既有写操作又有读操作，
   ShardingJDBC 会怎么路由？（提示：事务中的读也会走主库，保证数据一致性）

4. 读写分离 + 分库分表叠加后，一共有几种数据源？
   请列出所有物理数据源的名称。
```

---

## 6. Phase 7 详细学习指南：绑定表

### 问题演示

假设 `tb_voucher` 和 `tb_voucher_detail` 都是 2 库 2 表（共 4 张物理表）。

**不做绑定表配置时**，执行以下 JOIN：
```sql
SELECT v.title, d.description
FROM tb_voucher v
JOIN tb_voucher_detail d ON v.id = d.voucher_id
WHERE v.id = 1001
```

ShardingJDBC 不知道两张表有相同的分片策略，为了保证结果正确，它必须做**笛卡尔积**：

```
ds_0: tb_voucher_0 JOIN tb_voucher_detail_0  ← SQL 1
ds_0: tb_voucher_0 JOIN tb_voucher_detail_1  ← SQL 2
ds_1: tb_voucher_1 JOIN tb_voucher_detail_0  ← SQL 3
ds_1: tb_voucher_1 JOIN tb_voucher_detail_1  ← SQL 4
```

虽然 `WHERE v.id = 1001` 可以精确路由到 `tb_voucher` 的某张表，但 `tb_voucher_detail` 的路由无法确定，所以要扫描该库的所有表。结果是 **2~4条SQL**。

**配置绑定表后**，ShardingJDBC 知道两张表的分片策略相同：
```yaml
bindingTables:
  - tb_voucher, tb_voucher_detail
```

它推断出：`id=1001` 在 `tb_voucher` 中路由到了 `_0` 表，那么在 `tb_voucher_detail` 中也一定在 `_0` 表（因为策略一样）。所以：

```
ds_0: tb_voucher_0 JOIN tb_voucher_detail_0  ← 只有 1 条 SQL！
```

### 步骤 7.1 — 准备数据

在"绑定表"Tab中：
- 优惠券ID填 `1001`
- 标题填 `50元代金券`
- 详情描述填 `全场通用，不可叠加使用`
- 点击"同时创建优惠券+详情"

这个操作会同时向 `tb_voucher` 和 `tb_voucher_detail` 各插入一条记录，ID都是 `1001`。

**观察日志：**
```
--- tb_voucher 插入 ---
Logic SQL: INSERT INTO tb_voucher ( id, shop_id, title, ... ) VALUES ( ?, ?, ? ... )
Actual SQL: ds_X_write ::: INSERT INTO tb_voucher_Y ( id, shop_id, title, ... ) VALUES ( ?, ?, ? ... )

--- tb_voucher_detail 插入 ---
Logic SQL: INSERT INTO tb_voucher_detail ( id, voucher_id, description, ... ) VALUES ( ?, ?, ? ... )
Actual SQL: ds_X_write ::: INSERT INTO tb_voucher_detail_Y ( id, voucher_id, description, ... ) VALUES ( ?, ?, ? ... )
```

验证：两条 INSERT 的 `ds_X` 和 `_Y` 是否一致？（应该是的，因为 id 相同，分片算法相同）

**去 MySQL 验证：**
```sql
SELECT id, title FROM hmdp_0.tb_voucher_0;
SELECT id, title FROM hmdp_0.tb_voucher_1;
SELECT id, title FROM hmdp_1.tb_voucher_0;
SELECT id, title FROM hmdp_1.tb_voucher_1;

SELECT id, description FROM hmdp_0.tb_voucher_detail_0;
SELECT id, description FROM hmdp_0.tb_voucher_detail_1;
SELECT id, description FROM hmdp_1.tb_voucher_detail_0;
SELECT id, description FROM hmdp_1.tb_voucher_detail_1;
```

确认：两条数据是否在**同一库的同一张表**中？（比如都在 `hmdp_0` 的 `_0` 表中）

再多插入几组数据（id=1002, 1003, 1004），验证分片规律。

### 步骤 7.2 — 绑定表 JOIN 查询

输入 `1001`，点击"JOIN查询"。

**观察日志：**
```
Logic SQL: SELECT v.id, v.title, v.pay_value, d.description, d.usage_notes 
           FROM tb_voucher v 
           JOIN tb_voucher_detail d ON v.id = d.voucher_id 
           WHERE v.id = ?
Actual SQL: ds_0_write ::: SELECT v.id, v.title, v.pay_value, d.description, d.usage_notes 
                            FROM tb_voucher_0 v 
                            JOIN tb_voucher_detail_0 d ON v.id = d.voucher_id 
                            WHERE v.id = ?
```

关键发现：
- **只有 1 条 Actual SQL**
- 逻辑表名 `tb_voucher` 变成了 `tb_voucher_0`，`tb_voucher_detail` 变成了 `tb_voucher_detail_0`
- 两张表都在同一分片（`_0`），所以 JOIN 在物理层面就是普通的同库表连接
- 没有跨库、没有笛卡尔积、没有多余查询

### 步骤 7.3 — 去掉绑定表配置（对比实验）

**临时修改 `shardingsphere.yml`**，注释掉绑定表配置：

```yaml
    # bindingTables:
    #   - tb_voucher, tb_voucher_detail
```

重启应用，再次执行同样的 JOIN 查询。

**观察日志：** SQL 条数可能变成 2 条（同一个库的两张表都 JOIN 了一次）。

**改回配置并重启。**

### 步骤 7.4 — 不带分片键的 JOIN

点击"JOIN全量查询"。

**观察日志：**
```
Actual SQL: ds_0_write ::: SELECT ... FROM tb_voucher_0 v JOIN tb_voucher_detail_0 d ON v.id = d.voucher_id
Actual SQL: ds_0_write ::: SELECT ... FROM tb_voucher_0 v JOIN tb_voucher_detail_1 d ON v.id = d.voucher_id
Actual SQL: ds_1_write ::: SELECT ... FROM tb_voucher_1 v JOIN tb_voucher_detail_0 d ON v.id = d.voucher_id
Actual SQL: ds_1_write ::: SELECT ... FROM tb_voucher_1 v JOIN tb_voucher_detail_1 d ON v.id = d.voucher_id
```

**4条SQL！** 无论是否配置绑定表，不带分片键时都必须全库扫描。绑定表只在**带分片键的 JOIN** 场景下生效。

### 步骤 7.5 — 三种场景对比总结

| 场景 | SQL 条数 | 说明 |
|:-----|:--------:|:-----|
| 带分片键 + 绑定表 | **1条** | 最优：精确路由到同一分片 |
| 带分片键 + 不绑定 | **2~4条** | 笛卡尔积，每张表都要 JOIN 一次 |
| 不带分片键 + 绑定表 | **4条** | 绑定表无法帮助，必须全库扫描 |
| 不带分片键 + 不绑定 | **4条** | 最差情况 |

### 步骤 7.6 — 深度练习

```
练习题：

1. 绑定表的前提条件是什么？
   两表的分片策略必须满足哪些要求？

2. 如果 tb_voucher 按 id % 2 分片，tb_voucher_detail 按 id % 4 分片，
   它们能配置为绑定表吗？为什么？

3. 在你的项目中，还有哪些表适合配置为绑定表？
   它们的分片策略是什么？

4. 绑定表和广播表有什么区别？
   - 广播表：整个表的数据在每个库都有完整副本
   - 绑定表：数据按相同规则分散，JOIN时只在同一分片内进行
```

---

## 总结：架构全景

```
┌─────────────────────────────────────────────────────┐
│                    应用层 (Controller)                │
│         INSERT / SELECT / UPDATE / DELETE             │
└──────────────────────┬──────────────────────────────┘
                       │ Logic SQL
                       ▼
┌──────────────────────────────────────────────────────┐
│              ShardingJDBC (JVM内嵌)                   │
│                                                      │
│  ┌────────────────────────────────────────────────┐  │
│  │           分库分表路由引擎 (!SHARDING)          │  │
│  │                                                │  │
│  │  tb_user:       id % 2 → 库, id % 2 → 表      │  │
│  │  tb_user_phone: hashCode(phone) % 2            │  │
│  │  tb_voucher:    id % 2 (绑定表: +detail)       │  │
│  │  tb_voucher_order: userId→库, voucherId→表     │  │
│  │  tb_seckill:    intdiv(2) % 2                  │  │
│  │  tb_config:     固定 ds_0 (不分片)             │  │
│  │  tb_shop:       广播表 (所有库同步)            │  │
│  │  tb_voucher_detail: id % 2 (绑定表)            │  │
│  └────────────────────┬───────────────────────────┘  │
│                       │ 路由结果: ds_X.tb_xxx_Y      │
│                       ▼                              │
│  ┌────────────────────────────────────────────────┐  │
│  │        读写分离路由引擎 (!READWRITE_SPLITTING)  │  │
│  │                                                │  │
│  │  INSERT/UPDATE/DELETE → ds_X_write (主库)       │  │
│  │  SELECT              → ds_X_read  (从库)       │  │
│  └────────────────────┬───────────────────────────┘  │
│                       │ 最终 SQL                      │
└───────────────────────┼──────────────────────────────┘
                        ▼
        ┌───────────────┼───────────────┐
        ▼               ▼               ▼
  ds_0_write       ds_0_read      ds_1_write/read
  (hmdp_0 主)     (hmdp_0 从)    (hmdp_1 主/从)
```

**你现在掌握的 ShardingJDBC 知识：**

```
分库分表核心原理      ████████████████████████████████  90%
分片策略与算法        ████████████████████████████████  85%
SQL路由与执行原理     ████████████████████████████████  80%
广播表              ████████████████████████████████  90%
绑定表              ████████████████████████████████  75%  ← 新增
读写分离            ████████████████████████████████  70%  ← 新增
配置体系            ████████████████████████████████  95%
分布式事务          ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░   0%
数据加密/影子库      ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░   0%
```

覆盖度从 60% 提升到了 **75%**，核心能力已经比较完整。剩余的分布式事务、数据加密等属于"锦上添花"，可以在实际项目中按需学习。