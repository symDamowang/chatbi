# ChatBI 原生 Demo 基线

本目录用于保存不依赖专用 ChatBI 框架的本地 ChatBI Demo，并作为后续框架方案的对照基线。

当前基线标签：`native-demo-v1`。

## 目标

用 MySQL + DeepSeek API + 语义层 + SQL 安全校验 + Streamlit 搭建一个可演示的电信 ChatBI 问数原型。

## 第一阶段范围

- 上周各地市投诉量排名是多少？
- 最近一个月南京宽带流失率是多少？
- 哪个小区掉线投诉最多？
- 南京本月投诉量和网络质差率是否一起上升？

## 当前目录

```text
chatbi_pro/
  config/semantic_layer.yaml
  docs/
  sql/schema.sql
  sql/seed_data.sql
  src/
  .env.example
```

## 数据库

默认库名：

```text
chatbi_demo
```

初始化顺序：

```text
sql/schema.sql
sql/seed_data.sql
```

## 本地配置

请在下面文件中填写 DeepSeek API Key：

```text
D:\codex_proj\etl\chatbi_pro\.env
```

需要填写的位置：

```env
DEEPSEEK_API_KEY=你的完整DeepSeek_API_Key
```

## 启动

进入目录：

```powershell
cd D:\codex_proj\etl\chatbi_pro
```

启动页面：

```powershell
python -m streamlit run app.py --server.port 8501 --server.address 127.0.0.1 --server.headless true --browser.gatherUsageStats false
```

## 阶段文档

- `docs/第一阶段原生Demo总结.md`
- `docs/版本基线说明.md`
- `docs/本地运行说明.md`

后续 WrenAI 等框架实验将在同级独立项目中进行，不直接混入本项目。
