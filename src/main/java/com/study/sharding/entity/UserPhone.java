package com.study.sharding.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;
import java.time.LocalDateTime;

/** Phase 2: 分片键 phone, HASH_MOD分片 */
@Data
@TableName("tb_user_phone")
public class UserPhone {
    @TableId(type = IdType.ASSIGN_ID)
    private Long id;
    private Long userId;
    private String phone;
    private LocalDateTime createTime;
    private LocalDateTime updateTime;
}
