package com.study.sharding.controller;

import com.study.sharding.common.R;
import com.study.sharding.entity.Shop;
import com.study.sharding.mapper.ShopMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;
import java.util.List;

/**
 * Phase 5: tb_shop — 广播表
 * 不分片，数据自动同步到所有数据源
 * 学习要点:
 *   - INSERT 时观察日志：ShardingJDBC向每个库都发送了INSERT
 *   - UPDATE/DELETE 同样同步到所有库
 *   - SELECT 只从一个库读取(因为数据一样)
 *   - 广播表可以与分片表做JOIN，不会跨库
 */
@RestController
@RequestMapping("/api/shop")
public class ShopController {

    @Autowired
    private ShopMapper shopMapper;

    @PostMapping
    public R<Shop> create(@RequestBody Shop shop) {
        shopMapper.insert(shop);
        return R.ok(shop);
    }

    @GetMapping("/{id}")
    public R<Shop> getById(@PathVariable Long id) {
        return R.ok(shopMapper.selectById(id));
    }

    @GetMapping
    public R<List<Shop>> list() {
        return R.ok(shopMapper.selectList(null));
    }

    @PutMapping
    public R<Shop> update(@RequestBody Shop shop) {
        shopMapper.updateById(shop);
        return R.ok(shop);
    }
}
