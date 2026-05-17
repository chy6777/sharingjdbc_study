package com.study.sharding.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;
import java.time.LocalDateTime;

/** Phase 3b: 分片键 voucher_id, INLINE(intdiv)分片 */
@Data
@TableName("tb_seckill_voucher")
public class SeckillVoucher {
    @TableId(type = IdType.ASSIGN_ID)
    private Long id;
    private Long voucherId;
    private Integer initStock;
    private Integer stock;
    private String allowedLevels;
    private Integer minLevel;
    private LocalDateTime createTime;
    private LocalDateTime beginTime;
    private LocalDateTime endTime;
    private LocalDateTime updateTime;
}
