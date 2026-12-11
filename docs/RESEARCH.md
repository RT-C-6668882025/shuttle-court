# 羽毛球对决 · 技术资料库（What / How / Why）

关联：[产品路线图](../ROADMAP.md) · [项目说明](../README.md)

本文件汇总此前对话中明确列出的专项研究、GitHub Star 候选、开发工具、商业资产和游戏参考，共 71 条。它是技术调研索引，不是依赖清单，也不是集成完成证明。历史候选来自此前搜索与清单记录，本轮只重新核对了部分核心论文和项目入口；其余链接、描述、许可证、价格及兼容性须在使用前逐个检查。所有 How 是本项目的拟议集成方案，不代表资源已经实现该方案。

## 使用原则

- What：资源的类型、能力和边界。
- How：计划如何验证、抽取、移植或集成。
- Why：解决哪一个实际问题、为什么值得投入。
- 状态：区分重新核对入口、历史线索、Star 候选；无任何一项仅凭资料登记就算已集成或验收。
- 先固定版本/commit、审查 LICENSE、模型权重/数据/素材的独立条款，再下载运行并记录测试。无明确授权不复制、不发布；商业/非商业/科研限制不可混用。
- 商业资源只登记链接，不购买、不提交文件；优先使用自建和可合法再分发的资产。

## A. 羽毛球空气动力学与碰撞（V0.3）

### A01 · [Badminton Shuttlecock Simulator](https://github.com/samkang10/badminton-shuttlecock-simulator)

- **What（是什么）：** 专项飞行仿真代码，涉及阻力、姿态、翻转及速度相关参数。
- **How（怎么用）：** 读取模型、参数和测试；用 Godot 向量与定步长积分器重新实现，逐条对照轨迹；独立于渲染。
- **Why（为什么）：** 现有 flight.gd 是分轴简化阻力，专项模型可帮助还原高速衰减与翻转。
- **状态与限制：** 核心优先；已复核项目入口，MIT 声明和测试仍需在固定提交上核验

### A02 · [BadSim](https://bnlr.uk/badsim)

- **What（是什么）：** Unity 羽毛球飞行演示。
- **How（怎么用）：** 对比同一出球速度、角度、球种的落点与过网高度；不直接引入 Unity 运行时。
- **Why（为什么）：** 提供可交互的轨迹校准参考。
- **状态与限制：** 历史线索；源码与授权待核

### A03 · [The Physics of Badminton (2015)](https://doi.org/10.1088/1367-2630/17/6/063001)

- **What（是什么）：** Cohen 等对羽毛球飞行和击球后翻转的物理研究。
- **How（怎么用）：** 建立重力、空气阻力、恢复姿态的力矩模型；提取公开实验曲线，编写回归测试。
- **Why（为什么）：** 羽毛球不是普通抛物线，姿态与强空气阻力是专项模拟基础。
- **状态与限制：** 已复核论文入口；按引用规范使用

### A04 · [Shuttlecock velocity decay after smash and slice shots](https://doi.org/10.1088/1402-4896/ae5361)

- **What（是什么）：** 杀球和切球速度衰减研究。
- **How（怎么用）：** 取得实验条件、速度时间曲线与适用范围，再拟合阻力和旋转参数。
- **Why（为什么）：** 区分杀球与切球的实际速度变化。
- **状态与限制：** 历史线索；论文全文及数据待核

### A05 · [Shuttlecock Impact FEM](https://github.com/sgm7373/Modelling-of-Badminton-Shuttlecock-Impact-on-Ground-using-FEM-and-Tensor-Field-Visualization)

- **What（是什么）：** 羽毛球落地有限元模拟及张量可视化候选。
- **How（怎么用）：** 研究地面接触、形变和耗能，提取简化落地参数。
- **Why（为什么）：** 落地与拍面接触是两类碰撞，不能混用系数。
- **状态与限制：** 历史线索；不直接作为球拍碰撞库

### A06 · [TableTennis](https://github.com/dryanguasr/TableTennis)

- **What（是什么）：** 乒乓球碰撞、轨迹与基准仿真候选。
- **How（怎么用）：** 借鉴相对速度、接触法线、摩擦与碰撞回归测试结构；重新标定羽毛球参数。
- **Why（为什么）：** 跨球类复用算法而非球体物理参数。
- **状态与限制：** 历史线索；代码、许可证及测试数量待核

### A07 · [VR 乒乓球碰撞研究](https://pmc.ncbi.nlm.nih.gov/articles/PMC11026324/)

- **What（是什么）：** 高速虚拟球拍碰撞检测参考。
- **How（怎么用）：** 核对论文中的连续检测方案，用上一帧与当前帧位置做扫掠、细分与接触时间计算。
- **Why（为什么）：** 高速击球容易穿透普通离散碰撞体。
- **状态与限制：** 历史线索；具体实验结论待全文复核

### A08 · [Unreal 网球模拟研究](https://pmc.ncbi.nlm.nih.gov/articles/PMC13083433/)

- **What（是什么）：** 球拍跟踪与实时碰撞研究候选。
- **How（怎么用）：** 研究时间同步、拍头运动与延迟补偿；在 Godot 重写必要算法。
- **Why（为什么）：** 击球判定必须与动作接触时刻一致。
- **状态与限制：** 历史线索；全文待核

### A09 · [The Physics of Racket–Shuttle Energy Transfer in Badminton](https://harpendenracqueteers.com/wp-content/uploads/2026/10/racket-shuttle-physics.pdf)

- **What（是什么）：** 球拍与球能量传递技术报告候选，非同行评审依据。
- **How（怎么用）：** 仅将此前记录的质量、接触时间、恢复系数等作为待验证假设；逐项与实验文献交叉校准。
- **Why（为什么）：** 为简化碰撞求解器提供参数搜索起点，而不是直接写死常数。
- **状态与限制：** 低证据等级；报告真实性、参数条件及数值均待核

### A10 · [Impact Characteristics of a Badminton Racket with Realistic Finite Element Modeling](https://doi.org/10.3390/proceedings2020049106)

- **What（是什么）：** 球拍线床与偏心击球有限元研究。
- **How（怎么用）：** 读取非均匀线张力和偏离中心的响应，拟合甜区、偏心方向误差等代理参数。
- **Why（为什么）：** 让拍面位置和线床属性影响击球，而不在手机每帧运行 FEM。
- **状态与限制：** 已复核论文入口

### A11 · [Experimental and Computer Simulation Studies on Badminton Racquet Strings](https://pmc.ncbi.nlm.nih.gov/articles/PMC10346262/)

- **What（是什么）：** 球线材料、张力、形变与应力研究。
- **How（怎么用）：** 用实验条件和结果建立装备配置表，拟合弹性/能量损失；限定适用范围。
- **Why（为什么）：** 不同磅数与球线应有可解释的差异。
- **状态与限制：** 已复核论文入口

## B. 专项动作、人体数据与比赛数据（V0.4/V0.5/V0.7）

### B01 · [BadmintonGRF](https://github.com/KenyaNiu/BadmintonGRF)

- **What（是什么）：** 羽毛球多模态动作与地面反作用力数据集。
- **How（怎么用）：** 依据 C3D/视频/数据说明提取脚步时序与重心，授权允许时再转换骨骼动画。
- **Why（为什么）：** 步法、起跳和落地需要真实动力学参考。
- **状态与限制：** 论文存在已复核 https://arxiv.org/abs/2605.01876；数据权限待核，不默认商用

### B02 · [ChainBMD](https://github.com/fangluoning/ChainBMD)

- **What（是什么）：** 骨骼关节与人体发力链数据候选。
- **How（怎么用）：** 对齐髋、肩、肘、腕的相对时序，提取挥拍阶段与关键姿势。
- **Why（为什么）：** 击球应从全身动力链产生，而不是只转动手臂。
- **状态与限制：** 历史线索；数据格式与许可证待核

### B03 · [MultiSenseBadminton](https://doi.org/10.6084/m9.figshare.c.6725706.v1)

- **What（是什么）：** 多传感器羽毛球动作数据集合。
- **How（怎么用）：** 检查传感器标定、时钟同步与动作标签，建立专项动作统计。
- **Why（为什么）：** 帮助区分不同挥拍方式并校准动作。
- **状态与限制：** 历史线索；各子数据授权待核

### B04 · [Badminton Motion MET](https://github.com/Exiaee/badminton-motion-met)

- **What（是什么）：** 多机位 3D 人体姿态重建候选。
- **How（怎么用）：** 从授权视频提取骨骼轨迹并重定向；清洗抖动、脚滑与遮挡。
- **Why（为什么）：** 补充专业运动动作的生产能力。
- **状态与限制：** 历史线索

### B05 · [TemPose](https://github.com/MagnusPetersenIbh/TemPose-BadmintonActionRecognition)

- **What（是什么）：** 羽毛球骨骼动作分类研究候选。
- **How（怎么用）：** 借鉴动作类别与时序识别，辅助离线标注；不强制在手机实时推理。
- **Why（为什么）：** 降低大量动作片段分类成本。
- **状态与限制：** 历史线索

### B06 · [BadmintonFusion35](https://github.com/mgck2nzwry-oss/BadmintonFusion35)

- **What（是什么）：** 多机位与惯性传感器动作采集候选。
- **How（怎么用）：** 验证采集协议后用于自录动作的同步与融合。
- **Why（为什么）：** 自建合法可分发动作库的备选路线。
- **状态与限制：** 历史线索

### B07 · [badminton-moves](https://github.com/Crazycreate/badminton-moves)

- **What（是什么）：** 32 个动作的解析数据与自绘动画查看器。
- **How（怎么用）：** 将动作分解、步法路径、发力顺序转换成状态机和动作需求；核对是否实际包含可用关键帧。
- **Why（为什么）：** 提供专项动作词汇与教学结构；并非现成 FBX。
- **状态与限制：** 已复核项目入口；MIT 声明需核

### B08 · [NitoMatch](https://github.com/nitocode/nitomatch)

- **What（是什么）：** 比赛分析、轨迹和计分候选。
- **How（怎么用）：** 查看真实数据字段与规则实现；能复用的部分再用于比赛状态机和回放。
- **Why（为什么）：** 连接击球、规则与赛后数据。
- **状态与限制：** 历史线索；功能与许可证待核

### B09 · [BadminSense](https://github.com/taizhouchen/BadminSense_Dataset)

- **What（是什么）：** 击球类型、拍面接触位置与质量的数据候选。
- **How（怎么用）：** 在授权范围内研究接触位置和动作的关联；不把受限数据打包进游戏。
- **Why（为什么）：** 帮助设计甜区与击球反馈。
- **状态与限制：** 历史线索；此前记录有非商业/禁止演绎限制，须核实

### B10 · [SportsCap](https://github.com/ChenFengYe/SportsCap)

- **What（是什么）：** 体育动作 3D 姿态重建研究。
- **How（怎么用）：** 在许可允许的素材上离线生成骨骼动作，手工清理后转入 Godot。
- **Why（为什么）：** 解决通用动作捕捉对快速运动的适配问题。
- **状态与限制：** 历史线索；模型与数据许可证分开审核

### B11 · [CMU Motion Capture](https://mocap.cs.cmu.edu/)

- **What（是什么）：** 通用人体动作捕捉数据库。
- **How（怎么用）：** 挑选跑步、转身等动作；按原始格式转换为 BVH/FBX/GLB，重定向到统一骨骼。
- **Why（为什么）：** 先补齐通用运动，专业挥拍另外处理。
- **状态与限制：** 历史线索；使用条款待核

### B12 · [BadmintonSkill-23](https://huggingface.co/datasets/NaichuanZheng/BadmintonSkill-23)

- **What（是什么）：** 专项击球分类视频数据候选。
- **How（怎么用）：** 用于授权范围内的动作分类、时序分析和测试；不得默认提取商业动画。
- **Why（为什么）：** 补足多击球类型的识别与对比样本。
- **状态与限制：** 历史线索；此前记录科研限制

### B13 · [Badminton Player Movements](https://data.mendeley.com/datasets/3sp4xntp34/1)

- **What（是什么）：** 羽毛球运动视频集合候选。
- **How（怎么用）：** 核查数据集说明与许可，选择有用步法视频并做姿态分析。
- **Why（为什么）：** 增加不同运动员、动作和视角样本。
- **状态与限制：** 历史线索

### B14 · [ShuttleArena / RL_badminton](https://github.com/pd2714/RL_badminton)

- **What（是什么）：** 羽毛球单打强化学习、二维运动员与三维高阻力球轨迹、自我对弈研究代码。
- **How（怎么用）：** 先提取观察、动作、奖励与战术探针，离线训练/验证；游戏运行时用规则策略或轻量模型。
- **Why（为什么）：** AI 对手应该会调动、回位和选择球路，而不只是追球。
- **状态与限制：** 已复核项目入口；代码与权重授权待核

### B15 · [ShuttleSet](https://arxiv.org/abs/2306.04948)

- **What（是什么）：** 职业羽毛球逐拍比赛数据集。
- **How（怎么用）：** 核对数据下载入口及授权，统计球路、落点、回合序列和战术分布。
- **Why（为什么）：** 让 AI 战术和训练模式更接近真实比赛。
- **状态与限制：** 历史线索；数据授权待核

## C. 动画资产、动画管线、建模与音效（V0.4/V0.6）

### C01 · [Player Motion Badminton](https://playermotion.games/packages/badminton)

- **What（是什么）：** 商业专项 FBX/GLB 动作包。
- **How（怎么用）：** 先预览、购买授权后导入；建立统一骨骼、动作事件和过渡；不把原始资产公开提交。
- **Why（为什么）：** 最快补齐专业步法、发球与击球动画。
- **状态与限制：** 已复核商品入口；此前 73 个动作，页面已显示 74；价格和条款可能变化；未购买

### C02 · [Player Motion Badminton Sounds](https://playermotion.games/animations/badminton)

- **What（是什么）：** 此前记录的专项音效商品入口。
- **How（怎么用）：** 先确认实际音效商品及下载授权，再映射到杀球、落地、鞋底摩擦事件。
- **Why（为什么）：** 声音对击球力量反馈很重要。
- **状态与限制：** 历史线索；入口可能是动画目录，音效数量、售价与授权待核；未购买

### C03 · [Cosindra Badminton Smash](https://cosindra.ai/motionsmith/motions/badminton-smash)

- **What（是什么）：** AI 生成杀球动作，首个版本可免费账户下载，FBX/GLB/BVH。
- **How（怎么用）：** 下载后重定向，标注起跳、接触与落地事件；检查动作准确性及许可。
- **Why（为什么）：** 低成本验证专业动作导入管线。
- **状态与限制：** 已复核产品入口；免费不等于可商用或可再分发

### C04 · [KinemIQ Free Game Animations](https://github.com/Kinemiq/free-game-animations)

- **What（是什么）：** 通用跑步、跳跃、闪避等动画候选。
- **How（怎么用）：** 导入适配统一骨骼与 AnimationTree；检查根运动、脚步和许可。
- **Why（为什么）：** 复用基础动作，专项挥拍仍需自建。
- **状态与限制：** 历史线索；此前记录 CC0，须核实

### C05 · [Rigger](https://github.com/asu37/Rigger)

- **What（是什么）：** 视频转动作、自动绑骨和重定向工具候选。
- **How（怎么用）：** 用授权录制素材生成动画，离线处理并导出 Godot 格式。
- **Why（为什么）：** 减少重复手工绑骨和关键帧工作。
- **状态与限制：** 历史线索

### C06 · [Godot Motion Matching](https://github.com/ItsAshn/godot-motion-matching)

- **What（是什么）：** 动作匹配及过渡工具候选。
- **How（怎么用）：** 研究特征索引、姿态查询、脚部 IK，先以状态机/AnimationTree 为基线。
- **Why（为什么）：** 让移动与挥拍衔接自然。
- **状态与限制：** 历史线索

### C07 · [球拍与羽毛球 GLB](https://www.innerscene.com/tools/library/3d-parts/badminton-racket-and-shuttlecock-9ee90567)

- **What（是什么）：** 球拍、球线与羽毛球模型候选。
- **How（怎么用）：** 核对尺度、轴向、网格质量和来源许可；简化模型后建立独立碰撞体。
- **Why（为什么）：** 减少基础装备建模工作。
- **状态与限制：** 历史线索；此前记录 CC0，须核实

### C08 · [Blender MCP](https://github.com/ahujasid/mcp-for-blender)

- **What（是什么）：** Agent 操控 Blender 的工具候选（此前清单链接）。
- **How（怎么用）：** 辅助生成球馆、装备和角色资产，人工检查拓扑、UV、骨骼后导出 GLB。
- **Why（为什么）：** 降低反复手工建模的成本。
- **状态与限制：** 历史线索；仓库身份与许可证待核

### C09 · [Hunyuan3D-2](https://github.com/Tencent-Hunyuan/Hunyuan3D-2)

- **What（是什么）：** 图像/文本驱动的三维资产生成。
- **How（怎么用）：** 离线生成球馆道具与装备草模，减面、重拓扑、烘焙。
- **Why（为什么）：** 提升资产生产速度，避免移动端运行生成模型。
- **状态与限制：** Star 清单候选；模型权重及输出许可待核

### C10 · [SAM 3D Objects](https://github.com/facebookresearch/sam-3d-objects)

- **What（是什么）：** 单图物体三维重建候选。
- **How（怎么用）：** 从自有或授权图片重建道具并修复几何。
- **Why（为什么）：** 现实装备和场馆道具建模参考。
- **状态与限制：** Star 清单候选

### C11 · [SAM 3D Body](https://github.com/facebookresearch/sam-3d-body)

- **What（是什么）：** 人体三维重建候选。
- **How（怎么用）：** 从授权人物图像建立人体比例/姿态参考，再制作匿名可用角色。
- **Why（为什么）：** 改善占位人体几何。
- **状态与限制：** Star 清单候选；不等同可游戏化骨骼角色

### C12 · [img2obj](https://github.com/vinhhien112/img2obj)

- **What（是什么）：** 图片转三维对象候选。
- **How（怎么用）：** 验证输出格式与拓扑，适用于低成本非关键道具。
- **Why（为什么）：** 增加可选资产生产方式。
- **状态与限制：** Star 清单候选

## D. 引擎、输入、Android 与开发基础（V0.2–V1.0）

### D01 · [Godot Jolt](https://github.com/godot-jolt/godot-jolt)

- **What（是什么）：** Godot 刚体物理集成。
- **How（怎么用）：** 核对项目当前 Godot 版本的内置 Jolt 与兼容性；用它处理环境碰撞，羽毛球保留专项求解。
- **Why（为什么）：** 通用物理与专项空气动力学职责分离。
- **状态与限制：** 历史候选；当前原型使用 Godot，未确认启用 Jolt

### D02 · [NOSHOT Controller](https://github.com/theRealUnd3rdog/Godot_Noshot_Controller)

- **What（是什么）：** 第一人称控制器候选。
- **How（怎么用）：** 借鉴镜头与移动反馈，为未来可选第一人称模式服务。
- **Why（为什么）：** 复用成熟交互思路，不改变默认第三人称。
- **状态与限制：** 历史线索

### D03 · [dot-mobile](https://github.com/modcommunity/dot-mobile)

- **What（是什么）：** 移动 FPS 操控候选。
- **How（怎么用）：** 参考滑动、触屏布局与输入映射；按羽毛球玩法裁剪。
- **Why（为什么）：** 移动设备操作应低摩擦。
- **状态与限制：** 历史线索

### D04 · [mobile_controls](https://github.com/HubbleCommand/mobile_controls)

- **What（是什么）：** Godot 虚拟摇杆和触屏输入候选。
- **How（怎么用）：** 验证多点触控、分辨率缩放与摇杆回中；与当前输入系统比较。
- **Why（为什么）：** 减少触控失灵与手势冲突。
- **状态与限制：** 历史线索

### D05 · [Virtual Joystick DX](https://github.com/Repechul/Virtual-Joystick-DX)

- **What（是什么）：** 虚拟摇杆候选。
- **How（怎么用）：** 参考摇杆死区、反馈与方向控制。
- **Why（为什么）：** 改善操作精度和手感。
- **状态与限制：** 历史线索

### D06 · [GodotExportForAndroid](https://github.com/Genouka/GodotExportForAndroid)

- **What（是什么）：** Android 自动构建参考。
- **How（怎么用）：** 只借鉴流程，保留仓库实际 Godot/SDK 版本和签名检查；旧版命令不能照搬。
- **Why（为什么）：** 降低 APK 发布摩擦。
- **状态与限制：** 历史线索；现有 Actions 为主

### D07 · [AnKi 3D Engine](https://github.com/godlikepanos/anki-3d-engine)

- **What（是什么）：** 现代 3D 引擎候选。
- **How（怎么用）：** 参考移动渲染与性能设计，不迁移已有 Godot 项目。
- **Why（为什么）：** 为高画质移动端优化提供备选技术。
- **状态与限制：** Star 清单候选

### D08 · [Xash3D](https://github.com/FWGS/xash3d-fwgs)

- **What（是什么）：** 跨平台 FPS 引擎候选。
- **How（怎么用）：** 借鉴输入、移动和移动端适配策略。
- **Why（为什么）：** 参考成熟实时游戏交互架构。
- **状态与限制：** Star 清单候选

### D09 · [OpenRW](https://github.com/rwengine/openrw)

- **What（是什么）：** GTA III 引擎重实现候选。
- **How（怎么用）：** 参考场景管理与资源加载，不导入原游戏资源。
- **Why（为什么）：** 用于研究大型 3D 项目架构。
- **状态与限制：** Star 清单候选

### D10 · [OpenCE](https://github.com/OpenCommunityEdition/OpenCE)

- **What（是什么）：** 此前记录的 Halo 跨平台移植候选。
- **How（怎么用）：** 核验仓库真实用途后参考 Android 适配；不复用未经授权游戏资源。
- **Why（为什么）：** 探索移动端 3D 游戏工程经验。
- **状态与限制：** Star 清单候选；项目身份待核

## E. AI 辅助开发（工具，不是游戏运行时依赖）

### E01 · [Claude-Code-Game-Studios](https://github.com/Donchitos/Claude-Code-Game-Studios)

- **What（是什么）：** 游戏开发 Agent 工作室候选。
- **How（怎么用）：** 将任务按策划、物理、动画、测试拆分，要求代码审查与验收。
- **Why（为什么）：** 降低多模块并行开发的协调成本。
- **状态与限制：** Star 清单候选

### E02 · [awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills)

- **What（是什么）：** 游戏开发 Agent 技能合集候选。
- **How（怎么用）：** 挑选 Godot、测试、渲染相关工作流，不批量安装未知脚本。
- **Why（为什么）：** 提供可复用工程流程。
- **状态与限制：** Star 清单候选

### E03 · [Godogen](https://github.com/htdt/godogen)

- **What（是什么）：** Agent 辅助 Godot 游戏生成候选。
- **How（怎么用）：** 在隔离分支试验场景或模块生成，通过测试后合并。
- **Why（为什么）：** 加速原型而不牺牲已有架构。
- **状态与限制：** Star 清单候选

### E04 · [Godogen 中文二开](https://github.com/liangdabiao/Godogen)

- **What（是什么）：** Godot 生成工具中文分支候选。
- **How（怎么用）：** 核对与上游差异，选择适配中文文档和工作流的部分。
- **Why（为什么）：** 减少学习和本地化摩擦。
- **状态与限制：** Star 清单候选

### E05 · [unity-mcp / CoplayDev](https://github.com/CoplayDev/unity-mcp)

- **What（是什么）：** Agent 与 Unity 编辑器交互候选。
- **How（怎么用）：** 借鉴场景编辑、测试和反馈闭环；当前 Godot 不直接依赖。
- **Why（为什么）：** 理解 AI 如何驱动引擎编辑器。
- **状态与限制：** Star 清单候选

### E06 · [Unity-MCP / IvanMurzak](https://github.com/IvanMurzak/Unity-MCP)

- **What（是什么）：** Unity MCP 工具候选。
- **How（怎么用）：** 比较工具接口设计与自动化测试能力。
- **Why（为什么）：** 为未来 Godot 自动化接口提供参考。
- **状态与限制：** Star 清单候选

### E07 · [OpenGame](https://github.com/nexu-io/opengame)

- **What（是什么）：** AI 游戏开发与发行候选。
- **How（怎么用）：** 核查实际工具能力后借鉴开发到发行流程。
- **Why（为什么）：** 降低独立游戏发布成本。
- **状态与限制：** Star 清单候选

### E08 · [OhMyGame](https://github.com/WhiteTowerAI/ohmygame)

- **What（是什么）：** AI 一人游戏工作室候选。
- **How（怎么用）：** 参考 Agent 协作与资产生产流程。
- **Why（为什么）：** 适配个人开发资源有限的情况。
- **状态与限制：** Star 清单候选

### E09 · [universal-modder](https://github.com/rehan-remade/universal-modder)

- **What（是什么）：** AI 游戏修改工具候选。
- **How（怎么用）：** 参考自动化修改与模组管理，不引入外部游戏专有素材。
- **Why（为什么）：** 为后续可扩展玩法提供思路。
- **状态与限制：** Star 清单候选

### E10 · [video-to-game](https://github.com/lovisdotio/video-to-game)

- **What（是什么）：** 视频到游戏候选。
- **How（怎么用）：** 先验证项目用途及产出，再评估是否适合场馆/动作生成。
- **Why（为什么）：** 探索现实素材转交互内容的效率。
- **状态与限制：** Star 清单候选；具体功能待核

### E11 · [open-source-games](https://github.com/bobeff/open-source-games)

- **What（是什么）：** 开源游戏资源索引。
- **How（怎么用）：** 按物理、动画、联机和授权持续补充可复用项目。
- **Why（为什么）：** 避免重复造轮子。
- **状态与限制：** Star 清单候选

## F. 完整游戏与交互参考（不计划直接作为依赖）

### F01 · [Claude-of-Duty](https://github.com/mshumer/Claude-of-Duty)

- **What（是什么）：** 3D 网页 FPS 演示候选。
- **How（怎么用）：** 参考输入、视角和实时交互反馈。
- **Why（为什么）：** 未来第一人称模式可借鉴。
- **状态与限制：** Star 清单候选

### F02 · [fable52-fps-repro](https://github.com/wquguru/fable52-fps-repro)

- **What（是什么）：** 单文件 FPS 演示候选。
- **How（怎么用）：** 分析最小 3D 游戏循环与移动控制。
- **Why（为什么）：** 帮助快速验证新交互。
- **状态与限制：** Star 清单候选

### F03 · [grandma-gta](https://github.com/andyhuo520/grandma-gta)

- **What（是什么）：** 网页开放世界演示候选。
- **How（怎么用）：** 参考三维场景组织和镜头。
- **Why（为什么）：** 提供轻量三维原型思路。
- **状态与限制：** Star 清单候选

### F04 · [liberty3d](https://github.com/Steinkoloss/liberty3d)

- **What（是什么）：** GTA 风格开放世界候选。
- **How（怎么用）：** 参考实体、场景和控制器组织。
- **Why（为什么）：** 作为非专项游戏架构对照。
- **状态与限制：** Star 清单候选

### F05 · [fable5-world-demo](https://github.com/Braffolk/fable5-world-demo)

- **What（是什么）：** Three.js 三维世界演示候选。
- **How（怎么用）：** 参考场景加载和渲染取舍。
- **Why（为什么）：** 快速评估视觉表达。
- **状态与限制：** Star 清单候选

### F06 · [Mindustry](https://github.com/Anuken/Mindustry)

- **What（是什么）：** 跨平台塔防 RTS。
- **How（怎么用）：** 参考输入适配、UI 与跨平台发布组织。
- **Why（为什么）：** 成熟开源游戏工程参考。
- **状态与限制：** Star 清单候选

### F07 · [Egregoria](https://github.com/Uriopass/Egregoria)

- **What（是什么）：** 3D 城市建造游戏。
- **How（怎么用）：** 参考场景管理、实体更新和性能分析。
- **Why（为什么）：** 提供较复杂 3D 工程的架构样本。
- **状态与限制：** Star 清单候选

### F08 · [Unciv](https://github.com/yairm210/Unciv)

- **What（是什么）：** 跨平台文明风格策略游戏。
- **How（怎么用）：** 参考 Android UI、设置、本地化和发行维护。
- **Why（为什么）：** 移动端体验与中文支持参考。
- **状态与限制：** Star 清单候选

### F09 · [bay-ride](https://github.com/StarKnightt/bay-ride)

- **What（是什么）：** 三维漫游/驾驶演示候选。
- **How（怎么用）：** 参考镜头平滑和环境表现。
- **Why（为什么）：** 改善场馆的空间体验。
- **状态与限制：** Star 清单候选

### F10 · [keyboardwarrior](https://github.com/elicoggins/keyboardwarrior)

- **What（是什么）：** 节奏打字游戏候选。
- **How（怎么用）：** 参考时机判定和输入反馈。
- **Why（为什么）：** 与击球时间窗设计有类比价值。
- **状态与限制：** Star 清单候选

### F11 · [CodeCombat](https://github.com/codecombat/codecombat)

- **What（是什么）：** 编程学习游戏。
- **How（怎么用）：** 参考教学、渐进式训练与反馈设计。
- **Why（为什么）：** 帮助多球训练和新手教程设计。
- **状态与限制：** Star 清单候选

### F12 · [Virtua Tennis 4](https://www.sega.com/)

- **What（是什么）：** 商业网球游戏，前期讨论中的体验参照。
- **How（怎么用）：** 只观察第三人称球场镜头、易上手操控及击球反馈，不复制代码与素材。
- **Why（为什么）：** 验证体育游戏可兼顾易玩和竞技深度。
- **状态与限制：** 体验参考；链接为发行商官网，不是源码

## G. 落地顺序与验收方式

| 阶段 | What | How | Why | 验收 |
| --- | --- | --- | --- | --- |
| V0.2 操控 | 中文、广角、击球时间窗 | 以现有 court.gd 为基础，先做真机和多点触控测试 | 用户先能找到球、打到球 | 球不遮挡、按钮状态与可击球范围一致 |
| V0.3 飞行 | 真实高速衰减、姿态 | A01、A03、A04：建立独立模型与轨迹基准，按精度/性能分级 | 球路真实且可测 | 同一初始条件结果可重复；用公开实验曲线评估误差 |
| V0.3 碰撞 | 拍面接触与甜区 | A06–A11：扫掠检测、相对速度、法向冲量、切向响应、简化线床 | 高速不穿透，击球质量有差异 | 击中/未击中/偏心/触网回归用例；报告误差 |
| V0.4 动作 | 角色骨骼和专项动作 | B 类数据、C 类工具：统一骨骼与击球事件，动画树/IK/重定向 | 动作必须与接触一致 | 击球帧、拍头位置、脚滑和过渡检查 |
| V0.5 AI | 战术选择和移动 | B14–B15：先规则基线，再离线自我对弈与比赛数据验证 | 对手能够判断、回位和调动 | 各难度可复现，评估回合长度和打法分布 |
| V0.6 视觉声音 | 球馆与音效 | C 类资源：原创/授权资产，移动端 LOD、音频事件与震动 | 画面与反馈增强沉浸感 | 真机帧时间、内存、发热和音画同步 |
| V0.7–V1.0 | 训练、规则、双打、联机 | 统一比赛状态、逐拍事件、回放与网络同步；D/F 类工程参考 | 让单打原型演化为完整体育游戏 | 规则测试、录像重放一致性、弱网与设备测试 |

### 尚未找到成熟可直接接入的模块

- 羽毛球专项实时拍面碰撞 SDK：自主实现并使用研究校准。
- 可自由再分发的完整专业羽毛球骨骼动画包：先验证开源/自录方案；商业包仅作备选。
- 专项动作与击球接触同步：将球拍骨骼、扫掠碰撞、击球事件统一在同一时间基准。
- 完整六自由度模型的 Android 性能与真实性：尚未实测。
- 正式比赛规则、多人联机和稳定发布签名：需要独立实现或验证，不因资料存在而宣称完成。

### 单项调研记录模板

```text
资源 ID / 名称：
版本 / commit / DOI：
What：
How：
Why：
许可证（代码、数据、权重、资产分别记录）：
最小复现实验：
实际测试结果 / 设备：
适用边界：
决策：采用 / 改写 / 仅参考 / 放弃
关联路线图任务：
```
