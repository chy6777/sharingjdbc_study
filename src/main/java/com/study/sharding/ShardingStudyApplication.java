package com.study.sharding;

import org.mybatis.spring.annotation.MapperScan;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
@MapperScan("com.study.sharding.mapper")
public class ShardingStudyApplication {
    public static void main(String[] args) {
        SpringApplication.run(ShardingStudyApplication.class, args);
    }
}
