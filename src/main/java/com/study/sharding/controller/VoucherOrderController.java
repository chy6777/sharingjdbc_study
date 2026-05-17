package com.study.sharding.controller;

import com.study.sharding.common.R;
import com.study.sharding.entity.VoucherOrder;
import com.study.sharding.mapper.VoucherOrderMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;
import java.util.List;

/**
 * Phase 4: tb_voucher_order — 库键与表键不同
 * 库分片键: user_id  (同一用户的订单在同一库)
 * 表分片键: voucher_id (同一优惠券的订单在同一表)
 * 学习要点:
 *   - 分库键和分表键可以不同
 *   - 查询时只带 user_id → 路由到正确库，但需要扫描该库所有表
 *   - 查询时只带 voucher_id → 路由到正确表，但需要扫描所有库
 *   - 查询时同时带 user_id + voucher_id → 精确路由到1库1表
 *   - 这是ShardingJDBC中最重要的学习点之一
 */
@RestController
@RequestMapping("/api/order")
public class VoucherOrderController {

    @Autowired
    private VoucherOrderMapper voucherOrderMapper;

    @PostMapping
    public R<VoucherOrder> create(@RequestBody VoucherOrder order) {
        voucherOrderMapper.insert(order);
        return R.ok(order);
    }

    /** 精确查询：同时带 user_id 和 voucher_id */
    @GetMapping("/query")
    public R<List<VoucherOrder>> query(@RequestParam Long userId,
                                       @RequestParam Long voucherId) {
        List<VoucherOrder> list = voucherOrderMapper.selectList(
                new com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<VoucherOrder>()
                        .eq("user_id", userId)
                        .eq("voucher_id", voucherId));
        return R.ok(list);
    }

    /** 按 userId 查询：路由到正确库，但需扫描该库两张表 */
    @GetMapping("/user/{userId}")
    public R<List<VoucherOrder>> getByUserId(@PathVariable Long userId) {
        List<VoucherOrder> list = voucherOrderMapper.selectList(
                new com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<VoucherOrder>()
                        .eq("user_id", userId));
        return R.ok(list);
    }

    /** 全表查询：扫描全部4张物理表 */
    @GetMapping
    public R<List<VoucherOrder>> list() {
        return R.ok(voucherOrderMapper.selectList(null));
    }
}
