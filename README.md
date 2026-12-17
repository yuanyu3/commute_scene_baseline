# Commute Scene Baseline + Constrained Agent Personalization

面向通勤的**端侧 HSMM 实时场景基线**与**低频受约束个性化**：在用户尚未完全离开锚点时预测离开并推送服务；实时环不调用 LLM，复盘时由 Agent 总结个人传感器时序，C++ 负责验证、选择强度并落盘模板。

共享算法以 `sa_cpp/` 为准。真机使用独立的 `helloworld_agent` 工程（SA 9902）。本仓库的 `sa_service/`（9903）仅供参考，请勿刷入真机。

> 当前实现入口：**[`docs/README.md`](docs/README.md)**；受约束个性化链路：**[`docs/CONTEXT_TEMPLATE_PERSONALIZATION.md`](docs/CONTEXT_TEMPLATE_PERSONALIZATION.md)**。

## 目录

| 路径 | 说明 |
|------|------|
| **`sa_cpp/`** | **算法权威源**：LeaveHsmm / SceneEngine / ProductStore / Evidence·Action / 主机测试 |
| `sa_service/` | OHOS SA 参考实现（9903 命名）；真机请用 `helloworld_agent` 9902 |
| `jiuwen_agent/` | 上下文模板 Agent（prompt + tools 契约） |
| `examples/personalizer_llm/` | 主机 DeepSeek/Jiuwen 个性化试跑 |
| `hap_debug/` | 可视化 HAP 参考；真机合并版在 `helloworld_agent/hap` |
| `config/` `schemas/` | θ / 锚点 / Schema |
| `docs/` | 架构与流程文档 |
| `scripts/` | 源码同步与依赖准备脚本 |

本地 `data/`、`output/`、Python 回放环境、构建目录、运行日志与密钥均被忽略，不属于产品源码。完整的提交边界和开发流程见 [`docs/REPOSITORY_GUIDE.md`](docs/REPOSITORY_GUIDE.md)。

## 产品流程（一句话）

```text
采集 → 每 tick HSMM + SceneEngine（无 LLM）→ 事后 Agent 合成模板 → C++ 全历史回放 → 安全提交
```

细节：[`docs/PRODUCT_FLOW.md`](docs/PRODUCT_FLOW.md)、[`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)。

## 场景状态

`AT_HOME` / `LEAVING_HOME` / `AT_COMPANY` / `LEAVING_COMPANY` / `COMMUTE` / `AWAY` / `UNKNOWN`

推送仅在 `LEAVING_*` 且仍 **INSIDE/NEAR**（禁止 OUTSIDE 推「带钥匙」）。

## 快速验证

```bash
# 在仓库根目录运行，需 CMake 3.16+ 和 C++17 编译器，无需 API 密钥或 JiuwenLite
cmake -S sa_cpp -B sa_cpp/build_wsl -DCOMMUTE_SA_BUILD_SMOKE=ON
cmake --build sa_cpp/build_wsl --target commute_scene_smoke -j4
./sa_cpp/build_wsl/commute_scene_smoke
```

## JiuwenLite 主机端个性化

Linux 或 WSL 下安装 Clang、libc++、libc++abi 开发包和 libcurl 运行库。从 SDK 提供方获取与主机架构匹配的 JiuwenLite，保留完整的 `src/` 头文件树。Git 不分发该 SDK。OpenHarmony 参考工程通过 GN 的 `jiuwen_core:jiuwen_core` 引入系统组件，手机端不使用 Linux 主机库。

```bash
export JIUWEN_ROOT="/path/to/jiuwenlite"
# 默认从 $JIUWEN_ROOT/src/include/Agent.h 和 $JIUWEN_ROOT/lib/ 查找依赖
# 若使用本地交付包中的两份 SO，取消下一行注释，仍需匹配的 SDK 头文件
# export JIUWEN_LIB_DIR="$PWD/third_party/bbpjiuwen/lib"

# 仅构建和检查动态依赖，不发送请求
cmake -S examples/personalizer_llm -B examples/personalizer_llm/build -DCMAKE_CXX_COMPILER=clang++
cmake --build examples/personalizer_llm/build -j4
LD_LIBRARY_PATH="${JIUWEN_LIB_DIR:-$JIUWEN_ROOT/lib}" ldd examples/personalizer_llm/build/personalizer_llm
```

确认输出中 `libbbpjiuwen.so` 和间接依赖 `libmcp.so` 均已解析，且没有 `not found`。两份库应来自同一构建。更换 SDK 时使用新的构建目录或显式传入 `-DJIUWEN_ROOT=...` 和 `-DJIUWEN_LIB_DIR=...` 更新缓存。只在需要本地副本时运行 `bash scripts/sync_jiuwen_libs.sh`，它会覆盖仓库内这两个被忽略的 SO 文件。

### 调用远程模型

按 [配置模板](sa_service/etc/agent.env.example) 创建本机 `sa_service/etc/agent.env`，填写服务地址、密钥和模型。下列命令会调用外部 API 并可能更新数据目录中的模板，请使用脱敏历史副本。Windows 用户可直接在 WSL 内运行。

```bash
bash examples/personalizer_llm/run.sh sa_service/etc/agent.env \
  output/context_template_0812_history --no-fixture --debug
```

调试输出和工具调用记录见 [主机运行说明](examples/personalizer_llm/README.md)。历史实验脚本的数据目录需按本机情况指定。请勿提交密钥、原始轨迹或运行日志。

## 同步共享算法

修改共享算法后同步到 SA：

```powershell
# 检查两份代码是否一致（不写文件）
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\sync_scene_engine_to_sa.ps1 -Check

# 从 sa_cpp 权威源更新 OHOS vendored 副本
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\sync_scene_engine_to_sa.ps1
```

密钥：复制 `sa_service/etc/agent.env.example` → `agent.env`（勿提交）。文档总入口见 [`docs/README.md`](docs/README.md)，新个性化链路见 [`docs/CONTEXT_TEMPLATE_PERSONALIZATION.md`](docs/CONTEXT_TEMPLATE_PERSONALIZATION.md)。旧的直接改 θ 工具仍留作消融对照，但普通 Agent 宿主已禁止调用。
