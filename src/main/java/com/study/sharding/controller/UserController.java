package com.study.sharding.controller;

import com.study.sharding.common.R;
import com.study.sharding.entity.User;
import com.study.sharding.mapper.UserMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;
import java.util.List;

/**
 * Phase 1: tb_user — MOD分片
 * 分片键: id
 * 路由规则: id % 2 → 库, id % 2 → 表
 * 学习要点:
 *   - 插入时观察控制台SQL路由日志
 *   - 用 id 查询走精确路由(只查1库1表)
 *   - 不带 id 查询走全库扫描(查4张表)
 */
@RestController
@RequestMapping("/api/user")
public class UserController {

    @Autowired
    private UserMapper userMapper;

    @PostMapping
    public R<User> create(@RequestBody User user) {
        userMapper.insert(user);
        return R.ok(user);
    }

    @GetMapping("/{id}")
    public R<User> getById(@PathVariable Long id) {
        return R.ok(userMapper.selectById(id));
    }

    @GetMapping
    public R<List<User>> list() {
        return R.ok(userMapper.selectList(null));
    }

    @DeleteMapping("/{id}")
    public R<String> delete(@PathVariable Long id) {
        userMapper.deleteById(id);
        return R.ok("deleted");
    }
}
