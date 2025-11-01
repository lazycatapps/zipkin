# Zipkin for Lazycat Platform

## 项目简介

本项目是 [Zipkin](https://zipkin.io) 在 Lazycat 平台上的移植版本，让用户可以轻松地在 Lazycat 平台上一键部署和使用这个强大的开源分布式追踪系统。

Zipkin 是一个分布式追踪系统，用于收集和分析微服务架构中的时序数据，帮助开发者排查延迟问题。它能够追踪请求在各个服务之间的调用链路，分析性能瓶颈，定位故障来源。通过本项目，您可以在 Lazycat 平台上快速部署 Zipkin，享受便捷的分布式追踪服务。

## 主要功能

- 🔍 **跟踪查询和分析**：通过服务名、操作名、标签和持续时间查询追踪数据，深入了解服务调用的时间分布和成功率
- 📊 **可视化仪表盘**：提供单个追踪的可视化界面和依赖关系图，直观展示请求在应用间的流转路径
- 📡 **灵活的数据收集**：支持通过 HTTP、Kafka、gRPC、RabbitMQ、Apache Pulsar 等多种协议接收追踪数据
- 💾 **持久化存储**：内置 Elasticsearch 作为存储后端，确保追踪数据持久保存。也支持其他存储方案（Cassandra、内存存储等），可通过修改环境变量配置
- 🌐 **完整的 UI 界面**：提供 Web 界面查看追踪数据和依赖关系，支持错误路径识别

## 快速开始

在 Lazycat 平台上部署后，您可以：

1. 直接访问 Web 界面开始使用
2. 应用通过以下地址发送追踪数据：
   ```
   https://zipkin.{box-name}.heiyu.space/api/v2/spans
   ```
3. 通过 UI 查询和分析服务调用链路，定位性能问题
4. 可修改环境变量来切换存储后端（默认使用 Elasticsearch）

## 快速测试

使用测试脚本快速验证 Zipkin 功能：

```bash
curl -O https://raw.githubusercontent.com/lazycatapps/zipkin/main/test-zipkin.sh
chmod +x test-zipkin.sh
./test-zipkin.sh
```

该脚本将自动：
- 检查 Zipkin API 健康状态
- 发送简单追踪数据
- 发送多跨度追踪（模拟微服务调用链）
- 发送错误追踪
- 验证数据存储和查询功能

## 致谢

本项目基于开源社区的杰出贡献：

- **Zipkin 团队**：感谢 [Zipkin](https://github.com/openzipkin/zipkin) 项目团队开发和维护这个优秀的开源分布式追踪系统
- **开源社区**：感谢所有为 Zipkin 项目做出贡献的开发者和社区成员
- **Lazycat 平台**：提供便捷的应用部署和管理能力

## 版权说明

- 本仓库的打包配置文件采用 [Apache License 2.0](LICENSE)
- Zipkin 软件本身采用 [Apache License 2.0](https://github.com/openzipkin/zipkin/blob/master/LICENSE)

Copyright (c) 2025 Lazycat Apps

## 相关链接

- Zipkin 官方网站：https://zipkin.io/
- Zipkin 源代码：https://github.com/openzipkin/zipkin
- 本项目仓库：https://github.com/lazycatapps/zipkin

