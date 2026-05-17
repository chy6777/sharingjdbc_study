-- ============================================================
-- ShardingJDBC 学习项目 数据库初始化脚本
--
-- 学习要点：
--   hmdp_0 和 hmdp_1 是两个独立的物理数据库
--   每个库中都有 tb_xxx_0 和 tb_xxx_1 两张物理表
--   ShardingJDBC 负责将逻辑SQL路由到正确的库和表
-- ============================================================

DROP DATABASE IF EXISTS hmdp_0;
DROP DATABASE IF EXISTS hmdp_1;

CREATE DATABASE IF NOT EXISTS hmdp_0 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
CREATE DATABASE IF NOT EXISTS hmdp_1 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;

-- ============================================================
-- hmdp_0 库
-- ============================================================
USE hmdp_0;

-- ---------- Phase 1: tb_user (分片键: id, MOD分片) ----------
CREATE TABLE IF NOT EXISTS tb_user_0 (
                                         id          BIGINT       NOT NULL COMMENT '主键',
                                         phone       VARCHAR(11)  NOT NULL COMMENT '手机号码',
    password    VARCHAR(128) DEFAULT '' COMMENT '密码',
    nick_name   VARCHAR(32)  DEFAULT '' COMMENT '昵称',
    icon        VARCHAR(255) DEFAULT '' COMMENT '头像',
    create_time DATETIME     DEFAULT CURRENT_TIMESTAMP,
    update_time DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_phone (phone)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_user_1 (
                                         id          BIGINT       NOT NULL COMMENT '主键',
                                         phone       VARCHAR(11)  NOT NULL COMMENT '手机号码',
    password    VARCHAR(128) DEFAULT '' COMMENT '密码',
    nick_name   VARCHAR(32)  DEFAULT '' COMMENT '昵称',
    icon        VARCHAR(255) DEFAULT '' COMMENT '头像',
    create_time DATETIME     DEFAULT CURRENT_TIMESTAMP,
    update_time DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_phone (phone)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- Phase 2: tb_user_phone (分片键: phone, HASH_MOD分片) ----------
CREATE TABLE IF NOT EXISTS tb_user_phone_0 (
                                               id          BIGINT      NOT NULL COMMENT '主键',
                                               user_id     BIGINT      NOT NULL COMMENT '用户id',
                                               phone       VARCHAR(20) NOT NULL COMMENT '手机号',
    create_time DATETIME    DEFAULT CURRENT_TIMESTAMP,
    update_time DATETIME    DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_phone (phone)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_user_phone_1 (
                                               id          BIGINT      NOT NULL COMMENT '主键',
                                               user_id     BIGINT      NOT NULL COMMENT '用户id',
                                               phone       VARCHAR(20) NOT NULL COMMENT '手机号',
    create_time DATETIME    DEFAULT CURRENT_TIMESTAMP,
    update_time DATETIME    DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_phone (phone)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- Phase 3a: tb_voucher (分片键: id, MOD分片) ----------
CREATE TABLE IF NOT EXISTS tb_voucher_0 (
                                            id           BIGINT       NOT NULL COMMENT '主键',
                                            shop_id      BIGINT       NOT NULL COMMENT '商铺id',
                                            title        VARCHAR(255) NOT NULL COMMENT '标题',
    sub_title    VARCHAR(255) DEFAULT NULL COMMENT '副标题',
    rules        VARCHAR(512) DEFAULT NULL COMMENT '使用规则',
    pay_value    BIGINT       DEFAULT NULL COMMENT '支付金额(分)',
    actual_value BIGINT       DEFAULT NULL COMMENT '抵扣金额(分)',
    type         TINYINT      DEFAULT NULL COMMENT '优惠券类型',
    status       TINYINT      DEFAULT 1 COMMENT '状态:1上架,2下架,3过期',
    create_time  DATETIME     DEFAULT CURRENT_TIMESTAMP,
    update_time  DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_voucher_1 (
                                            id           BIGINT       NOT NULL COMMENT '主键',
                                            shop_id      BIGINT       NOT NULL COMMENT '商铺id',
                                            title        VARCHAR(255) NOT NULL COMMENT '标题',
    sub_title    VARCHAR(255) DEFAULT NULL COMMENT '副标题',
    rules        VARCHAR(512) DEFAULT NULL COMMENT '使用规则',
    pay_value    BIGINT       DEFAULT NULL COMMENT '支付金额(分)',
    actual_value BIGINT       DEFAULT NULL COMMENT '抵扣金额(分)',
    type         TINYINT      DEFAULT NULL COMMENT '优惠券类型',
    status       TINYINT      DEFAULT 1 COMMENT '状态:1上架,2下架,3过期',
    create_time  DATETIME     DEFAULT CURRENT_TIMESTAMP,
    update_time  DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- Phase 3b: tb_seckill_voucher (分片键: voucher_id, INLINE分片) ----------
CREATE TABLE IF NOT EXISTS tb_seckill_voucher_0 (
                                                    id             BIGINT   NOT NULL COMMENT '主键',
                                                    voucher_id     BIGINT   NOT NULL COMMENT '关联优惠券id',
                                                    init_stock     INT      NOT NULL COMMENT '初始库存',
                                                    stock          INT      NOT NULL COMMENT '当前库存',
                                                    allowed_levels VARCHAR(512) DEFAULT NULL COMMENT '允许参与的会员等级',
    min_level      INT      DEFAULT NULL COMMENT '最低会员等级',
    create_time    DATETIME DEFAULT CURRENT_TIMESTAMP,
    begin_time     DATETIME DEFAULT NULL COMMENT '生效时间',
    end_time       DATETIME DEFAULT NULL COMMENT '失效时间',
    update_time    DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_seckill_voucher_1 (
                                                    id             BIGINT   NOT NULL COMMENT '主键',
                                                    voucher_id     BIGINT   NOT NULL COMMENT '关联优惠券id',
                                                    init_stock     INT      NOT NULL COMMENT '初始库存',
                                                    stock          INT      NOT NULL COMMENT '当前库存',
                                                    allowed_levels VARCHAR(512) DEFAULT NULL COMMENT '允许参与的会员等级',
    min_level      INT      DEFAULT NULL COMMENT '最低会员等级',
    create_time    DATETIME DEFAULT CURRENT_TIMESTAMP,
    begin_time     DATETIME DEFAULT NULL COMMENT '生效时间',
    end_time       DATETIME DEFAULT NULL COMMENT '失效时间',
    update_time    DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- Phase 4: tb_voucher_order (库键:user_id 表键:voucher_id) ----------
CREATE TABLE IF NOT EXISTS tb_voucher_order_0 (
                                                  id          BIGINT   NOT NULL COMMENT '主键',
                                                  user_id     BIGINT   NOT NULL COMMENT '用户id',
                                                  voucher_id  BIGINT   NOT NULL COMMENT '优惠券id',
                                                  pay_type    TINYINT  DEFAULT NULL COMMENT '支付方式',
                                                  status      TINYINT  DEFAULT 1 COMMENT '状态:1正常,2取消',
                                                  create_time DATETIME DEFAULT CURRENT_TIMESTAMP,
                                                  pay_time    DATETIME DEFAULT NULL,
                                                  use_time    DATETIME DEFAULT NULL,
                                                  refund_time DATETIME DEFAULT NULL,
                                                  update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                                                  PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_voucher_order_1 (
                                                  id          BIGINT   NOT NULL COMMENT '主键',
                                                  user_id     BIGINT   NOT NULL COMMENT '用户id',
                                                  voucher_id  BIGINT   NOT NULL COMMENT '优惠券id',
                                                  pay_type    TINYINT  DEFAULT NULL COMMENT '支付方式',
                                                  status      TINYINT  DEFAULT 1 COMMENT '状态:1正常,2取消',
                                                  create_time DATETIME DEFAULT CURRENT_TIMESTAMP,
                                                  pay_time    DATETIME DEFAULT NULL,
                                                  use_time    DATETIME DEFAULT NULL,
                                                  refund_time DATETIME DEFAULT NULL,
                                                  update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                                                  PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------- Phase 5: tb_shop (广播表, 不分片, 两个库各一份) ----------
CREATE TABLE IF NOT EXISTS tb_shop (
                                       id          BIGINT UNSIGNED NOT NULL COMMENT '主键',
                                       name        VARCHAR(128)    NOT NULL COMMENT '商铺名称',
    type_id     BIGINT UNSIGNED NOT NULL COMMENT '商铺类型id',
    images      VARCHAR(1024)   NOT NULL COMMENT '商铺图片',
    area        VARCHAR(128)    DEFAULT NULL COMMENT '商圈',
    address     VARCHAR(255)    NOT NULL COMMENT '地址',
    x           DOUBLE          NOT NULL COMMENT '经度',
    y           DOUBLE          NOT NULL COMMENT '纬度',
    avg_price   BIGINT UNSIGNED DEFAULT NULL COMMENT '均价',
    sold        INT UNSIGNED    DEFAULT 0 COMMENT '销量',
    comments    INT UNSIGNED    DEFAULT 0 COMMENT '评论数',
    score       INT UNSIGNED    DEFAULT 0 COMMENT '评分(乘10)',
    open_hours  VARCHAR(32)     DEFAULT NULL COMMENT '营业时间',
    create_time DATETIME        DEFAULT CURRENT_TIMESTAMP,
    update_time DATETIME        DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- hmdp_1 库 (结构完全一致)
-- ============================================================
USE hmdp_1;

CREATE TABLE IF NOT EXISTS tb_user_0 (
                                         id BIGINT NOT NULL, phone VARCHAR(11) NOT NULL, password VARCHAR(128) DEFAULT '',
    nick_name VARCHAR(32) DEFAULT '', icon VARCHAR(255) DEFAULT '',
    create_time DATETIME DEFAULT CURRENT_TIMESTAMP, update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id), UNIQUE KEY uk_phone (phone)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_user_1 (
                                         id BIGINT NOT NULL, phone VARCHAR(11) NOT NULL, password VARCHAR(128) DEFAULT '',
    nick_name VARCHAR(32) DEFAULT '', icon VARCHAR(255) DEFAULT '',
    create_time DATETIME DEFAULT CURRENT_TIMESTAMP, update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id), UNIQUE KEY uk_phone (phone)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_user_phone_0 (
                                               id BIGINT NOT NULL, user_id BIGINT NOT NULL, phone VARCHAR(20) NOT NULL,
    create_time DATETIME DEFAULT CURRENT_TIMESTAMP, update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_phone (phone)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_user_phone_1 (
                                               id BIGINT NOT NULL, user_id BIGINT NOT NULL, phone VARCHAR(20) NOT NULL,
    create_time DATETIME DEFAULT CURRENT_TIMESTAMP, update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_phone (phone)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_voucher_0 (
                                            id BIGINT NOT NULL, shop_id BIGINT NOT NULL, title VARCHAR(255) NOT NULL,
    sub_title VARCHAR(255) DEFAULT NULL, rules VARCHAR(512) DEFAULT NULL,
    pay_value BIGINT DEFAULT NULL, actual_value BIGINT DEFAULT NULL,
    type TINYINT DEFAULT NULL, status TINYINT DEFAULT 1,
    create_time DATETIME DEFAULT CURRENT_TIMESTAMP, update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_voucher_1 (
                                            id BIGINT NOT NULL, shop_id BIGINT NOT NULL, title VARCHAR(255) NOT NULL,
    sub_title VARCHAR(255) DEFAULT NULL, rules VARCHAR(512) DEFAULT NULL,
    pay_value BIGINT DEFAULT NULL, actual_value BIGINT DEFAULT NULL,
    type TINYINT DEFAULT NULL, status TINYINT DEFAULT 1,
    create_time DATETIME DEFAULT CURRENT_TIMESTAMP, update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_seckill_voucher_0 (
                                                    id BIGINT NOT NULL, voucher_id BIGINT NOT NULL, init_stock INT NOT NULL,
                                                    stock INT NOT NULL, allowed_levels VARCHAR(512) DEFAULT NULL,
    min_level INT DEFAULT NULL, create_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    begin_time DATETIME DEFAULT NULL, end_time DATETIME DEFAULT NULL,
    update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_seckill_voucher_1 (
                                                    id BIGINT NOT NULL, voucher_id BIGINT NOT NULL, init_stock INT NOT NULL,
                                                    stock INT NOT NULL, allowed_levels VARCHAR(512) DEFAULT NULL,
    min_level INT DEFAULT NULL, create_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    begin_time DATETIME DEFAULT NULL, end_time DATETIME DEFAULT NULL,
    update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_voucher_order_0 (
                                                  id BIGINT NOT NULL, user_id BIGINT NOT NULL, voucher_id BIGINT NOT NULL,
                                                  pay_type TINYINT DEFAULT NULL, status TINYINT DEFAULT 1,
                                                  create_time DATETIME DEFAULT CURRENT_TIMESTAMP, pay_time DATETIME DEFAULT NULL,
                                                  use_time DATETIME DEFAULT NULL, refund_time DATETIME DEFAULT NULL,
                                                  update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                                                  PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_voucher_order_1 (
                                                  id BIGINT NOT NULL, user_id BIGINT NOT NULL, voucher_id BIGINT NOT NULL,
                                                  pay_type TINYINT DEFAULT NULL, status TINYINT DEFAULT 1,
                                                  create_time DATETIME DEFAULT CURRENT_TIMESTAMP, pay_time DATETIME DEFAULT NULL,
                                                  use_time DATETIME DEFAULT NULL, refund_time DATETIME DEFAULT NULL,
                                                  update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                                                  PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS tb_shop (
                                       id BIGINT UNSIGNED NOT NULL, name VARCHAR(128) NOT NULL, type_id BIGINT UNSIGNED NOT NULL,
    images VARCHAR(1024) NOT NULL, area VARCHAR(128) DEFAULT NULL, address VARCHAR(255) NOT NULL,
    x DOUBLE NOT NULL, y DOUBLE NOT NULL, avg_price BIGINT UNSIGNED DEFAULT NULL,
    sold INT UNSIGNED DEFAULT 0, comments INT UNSIGNED DEFAULT 0,
    score INT UNSIGNED DEFAULT 0, open_hours VARCHAR(32) DEFAULT NULL,
    create_time DATETIME DEFAULT CURRENT_TIMESTAMP, update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 插入广播表测试数据（两个库保持一致）
USE hmdp_0;
INSERT INTO tb_shop (id, name, type_id, images, area, address, x, y, avg_price, sold, comments, score, open_hours)
VALUES (1, '测试茶餐厅', 1, '/img/test.jpg', '大关', '测试路1号', 120.14, 30.31, 80, 100, 50, 45, '10:00-22:00');

USE hmdp_1;
INSERT INTO tb_shop (id, name, type_id, images, area, address, x, y, avg_price, sold, comments, score, open_hours)
VALUES (1, '测试茶餐厅', 1, '/img/test.jpg', '大关', '测试路1号', 120.14, 30.31, 80, 100, 50, 45, '10:00-22:00');
