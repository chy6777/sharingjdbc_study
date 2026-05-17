package com.study.sharding.controller;

import com.study.sharding.common.R;
import com.study.sharding.entity.UserPhone;
import com.study.sharding.mapper.UserPhoneMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;
import java.util.List;

/**
 * Phase 2: tb_user_phone — HASH_MOD分片
 * 分片键: phone (字符串类型)
 * 路由规则: hashCode(phone) % 2 → 库, hashCode(phone) % 2 → 表
 * 学习要点:
 *   - 字符串如何做分片键(通过hashCode)
 *   - 相同手机号查询一定走同一分片
 *   - 不同手机号可能落在不同分片
 */
@RestController
@RequestMapping("/api/user-phone")
public class UserPhoneController {

    @Autowired
    private UserPhoneMapper userPhoneMapper;

    @PostMapping
    public R<UserPhone> create(@RequestBody UserPhone userPhone) {
        userPhoneMapper.insert(userPhone);
        return R.ok(userPhone);
    }

    @GetMapping("/phone/{phone}")
    public R<UserPhone> getByPhone(@PathVariable String phone) {
        UserPhone one = userPhoneMapper.selectOne(
                new com.baomidou.mybatisplus.core.conditions.query.QueryWrapper<UserPhone>()
                        .eq("phone", phone));
        return R.ok(one);
    }

    @GetMapping
    public R<List<UserPhone>> list() {
        return R.ok(userPhoneMapper.selectList(null));
    }
}
