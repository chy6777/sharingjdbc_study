package com.study.sharding.controller;

import com.study.sharding.common.R;
import com.study.sharding.entity.SeckillVoucher;
import com.study.sharding.mapper.SeckillVoucherMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;
import java.util.List;

/**
 * Phase 3b: tb_seckill_voucher — INLINE(intdiv)分片
 * 分片键: voucher_id
 * 路由规则: (voucher_id / 2) % 2 → 表
 * 学习要点:
 *   - intdiv(2)%2 与普通 % 2 的区别
 *   - 连续ID的路由分布模式: 0,1,1,0,0,1,1,0...
 *   - voucher_id相同则路由到同一张表
 */
@RestController
@RequestMapping("/api/seckill-voucher")
public class SeckillVoucherController {

    @Autowired
    private SeckillVoucherMapper seckillVoucherMapper;

    @PostMapping
    public R<SeckillVoucher> create(@RequestBody SeckillVoucher sv) {
        seckillVoucherMapper.insert(sv);
        return R.ok(sv);
    }

    @GetMapping("/{voucherId}")
    public R<List<SeckillVoucher>> getByVoucherId(@PathVariable Long voucherId) {
        List<SeckillVoucher> list = seckillVoucherMapper.selectList(
                new com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<SeckillVoucher>()
                        .eq("voucher_id", voucherId));
        return R.ok(list);
    }

    @GetMapping
    public R<List<SeckillVoucher>> list() {
        return R.ok(seckillVoucherMapper.selectList(null));
    }
}
