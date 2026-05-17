package com.study.sharding.controller;

import com.study.sharding.common.R;
import com.study.sharding.entity.Voucher;
import com.study.sharding.mapper.VoucherMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;
import java.util.List;

/**
 * Phase 3a: tb_voucher — MOD分片
 * 分片键: id
 * 学习要点:
 *   - 与tb_user相同的分片策略，对比学习
 *   - 同一id路由结果一致(验证分片算法一致性)
 */
@RestController
@RequestMapping("/api/voucher")
public class VoucherController {

    @Autowired
    private VoucherMapper voucherMapper;

    @PostMapping
    public R<Voucher> create(@RequestBody Voucher voucher) {
        voucherMapper.insert(voucher);
        return R.ok(voucher);
    }

    @GetMapping("/{id}")
    public R<Voucher> getById(@PathVariable Long id) {
        return R.ok(voucherMapper.selectById(id));
    }

    @GetMapping
    public R<List<Voucher>> list() {
        return R.ok(voucherMapper.selectList(null));
    }

    @DeleteMapping("/{id}")
    public R<String> delete(@PathVariable Long id) {
        voucherMapper.deleteById(id);
        return R.ok("deleted");
    }
}
