#import "/template.typ": (
  Assign, IfElseChain, Return, While, algorithm, capfig, capsubfig, captab, equation-note, multicite, graduate-thesis, zh,
)

#show: graduate-thesis.with(
  ref-par-indent: "first-line", // 参考文献段落格式："none" | "first-line" | "hanging"
  degree: "master", // "master" | "doctor"，研究生学位级别
  track: "professional", // "academic" | "professional"，培养类型
  anonymous: false, // 是否开启盲审模式
  english-writing: false, // 是否用英文写作（国际研究生论文）
  colored-cover: true, // 是否启用彩色封面
  info: (
    title: ("基于语义表征约束的", "语音增强与分离方法"),
    title-en: "Speech Enhancement and Separation with Semantic Representation Constraints",
    student-id: "2024265560",
    class-no: "TN912.3", // TODO: 请对照《中国图书分类法》确认（语音信号处理常用 TN912.3）
    author: "李星辰",
    author-en: "Xingchen Li",
    department: "国家卓越工程师学院",
    major: "计算机技术",
    supervisor: ("谢磊", "教授"),
    co-supervisor: ("贾大炜", "正高"), // 企业导师（外封注明职称，中文内封同行顿号隔开）
    supervisor-en: "Lei Xie",
    submit-date: (2027, 1), // TODO: 按实际送审/答辩年月填写
    // 默认为全盲审模式，如果需要指定评阅人名单，可以在 info 中添加 reviewers 字段，如下所示：
    // reviewers: (
    //   ("xxx", "教授", "西北工业大学"),
    //   ("yyy", "教授", "西北工业大学"),
    // ),
    defence-committee: (
      date: (2027, 1, 1), // TODO: 按实际答辩日期填写
      chairman: ("赵某某", "教授", "西北工业大学"),
      members: (
        ("周某某", "教授", "西北工业大学"),
        ("吴某某", "副教授", "西北工业大学"),
      ),
      secretary: ("郑某某", "讲师", "西北工业大学"),
    ),
  ),
  abstract: (
    content: [
      真实场景中的语音交互系统常受到环境噪声、混响、声学回声以及多说话人重叠等因素的影响，语音质量与可懂度显著下降，进而导致自动语音识别等下游任务性能退化。近年来，自监督语音模型与语音语言模型的发展为语音处理提供了丰富的高层语义表征，使语音增强与分离由低层声学建模走向语义级建模成为可能。然而，现有方法仍面临三方面挑战：一是在算力受限的终端上难以兼顾回声抑制性能与低延迟、低复杂度；二是生成式语音增强在强失真条件下易产生语义幻觉，输出语音与原始内容不一致；三是长对话多人场景中说话人数量未知、语音重叠严重，分离系统难以稳定提升后端识别性能。

      针对上述问题，本文以语义表征约束为主线，围绕语音增强与语音分离开展研究，主要工作如下：

      （1）提出一种基于自监督语义表征约束的超轻量级声学回声消除方法 EchoFree。该方法采用线性滤波与神经后置滤波级联的结构，在分块频域自适应卡尔曼滤波估计线性回声的基础上，于 Bark 尺度谱域预测频带增益以抑制残余回声；并设计两阶段优化策略：先以冻结的 WavLM 模型逐层嵌入的均方误差作为表征约束，再以 Bark 域增益损失为主导进行微调，使语义表征仅参与训练而不增加推理开销。模型参数量仅 278K、算力 30 MMACs/s，在 ICASSP 2023 AEC Challenge 盲测集上，远端单讲 EchoMOS 达 4.20、近端单讲 DegMOS 达 3.27、双讲 EchoMOS/DegMOS 为 3.88/3.53，与参数量约其三倍、算力约其十倍的 DeepVQE-S 性能相当。

      （2）提出一种语义先验引导的低幻觉生成式通用语音增强方法 SenSE。该方法采用两阶段框架：第一阶段以语音语言模型建模语义先验，将退化语音映射为干净语音的语义标记序列；第二阶段以语义标记、退化语音与参考语音为条件，通过 flow matching 生成增强语音，并设计双路掩码条件训练策略，迫使模型依赖语义信息补全被掩蔽区域，从而缓解语义幻觉。在 DNS Challenge 无混响测试集上，dWER 降至 3.89%、SpeechBERTScore 达 0.942；在低信噪比 HardSet 上 dWER 为 8.93%，语义一致性与可懂度指标优于现有生成式方法。

      （3）面向长对话场景提出一种可变说话人数目的语音分离与识别联合优化方法。构建了包含语音活动检测打标、相似说话人采样与高效存储的多说话人数据仿真链路；在分离网络中引入自回归 Attractor 模块，同时预测说话人数量与说话人表征，并通过 FiLM 调制实现可变数目语音分离，与说话人日志任务联合训练；采用仿真数据预训练与实录数据 MixIT 微调相结合的训练策略；进一步以 AuT 中间层表征与 Qwen3-ASR 的识别输出为语义级监督，探索分离与识别的联合微调方式。在 Libri2Mix 测试集上，相比常规的“分离—识别”级联方案，所提方法的识别词错误率相对下降 22.8%。

      上述工作分别从训练期语义表征约束、生成过程语义先验引导与识别语义反馈三个层面，构建了语义约束下的语音增强与分离方法体系，对智能座舱、机内通话、远程会议等场景具有较好的应用价值。
    ],
    keywords: ("语音增强", "语音分离", "语义表征", "声学回声消除", "生成式模型"),
    funding: none, // 如需填写基金/企业项目支持，请替换为字符串
  ),
  abstract-en: (
    content: [
      In real-world speech interaction systems, speech is often degraded by ambient noise, reverberation, acoustic echo, and overlapping speakers, which substantially reduces speech quality and intelligibility and further degrades downstream tasks such as automatic speech recognition (ASR). Recent advances in self-supervised speech models and speech language models provide rich high-level semantic representations, making it possible to move speech enhancement and separation from low-level acoustic modeling toward semantic-level modeling. However, existing approaches still face three challenges: achieving competitive echo suppression on resource-constrained devices while satisfying low-latency and low-complexity requirements; mitigating semantic hallucination in generative speech enhancement under severe distortions, where the enhanced speech is inconsistent with the original content; and handling long-conversation multi-speaker scenarios with an unknown number of speakers and heavy overlap, where separation systems struggle to consistently improve downstream recognition.

      To address these problems, this thesis takes semantic representation constraint as the central thread and investigates speech enhancement and speech separation. The main contributions are as follows:

      (1) An ultra-lightweight acoustic echo cancellation method, EchoFree, constrained by self-supervised semantic representations. It cascades linear filtering with a neural post-filter that predicts Bark-scale band gains to suppress residual echo, and adopts a two-stage optimization strategy: the frozen WavLM layer-wise embeddings are first used as a representation constraint, followed by fine-tuning dominated by the Bark-domain gain loss, so that semantic representations are used only during training and incur no additional inference cost. With only 278K parameters and 30 MMACs/s, on the blind test set of the ICASSP 2023 AEC Challenge it achieves an EchoMOS of 4.20 for far-end single-talk, a DegMOS of 3.27 for near-end single-talk, and 3.88/3.53 for double-talk, comparable to DeepVQE-S, which uses about three times more parameters and ten times more computation.

      (2) A semantic-prior-guided generative universal speech enhancement method, SenSE, with reduced hallucination. It adopts a two-stage framework: in the first stage, a speech language model captures semantic priors and maps degraded speech to the semantic token sequence of clean speech; in the second stage, flow matching generates the enhanced speech conditioned on semantic tokens, degraded speech, and optional reference speech. A dual-path masked conditioning strategy forces the model to rely on semantic information to infer the masked regions, thereby alleviating semantic hallucination. On the DNS Challenge no-reverb test set, it achieves a dWER of 3.89% and a SpeechBERTScore of 0.942; on the low-SNR HardSet, the dWER is 8.93%, outperforming existing generative methods in semantic consistency and intelligibility.

      (3) A variable-speaker speech separation and recognition joint optimization method for long-conversation scenarios. A multi-speaker data simulation pipeline is constructed, including voice activity detection labeling, similar-speaker sampling, and efficient WebDataset storage. An autoregressive attractor module is introduced into the separation network to predict both the number of speakers and their representations, which are injected via FiLM modulation to support variable-speaker separation, and the module is trained jointly with speaker diarization. Training combines simulated-data pre-training with MixIT fine-tuning on real recordings. Furthermore, intermediate-layer representations of AuT and the output of Qwen3-ASR are used as semantic-level supervision to explore joint fine-tuning of separation and recognition. On the Libri2Mix test set, the proposed method reduces the word error rate by 22.8% relative to the conventional cascade of separation and recognition.

      The above works construct a semantic-constrained framework for speech enhancement and separation from three perspectives: training-time semantic representation constraints, generative semantic prior guidance, and recognition-level semantic feedback. The results are of practical value for intelligent cockpits, in-cabin communication, and online meetings.
    ],
    keywords: ("speech enhancement", "speech separation", "semantic representation", "acoustic echo cancellation", "generative model"),
    funding: none, // 如需填写基金/企业项目支持，请替换为字符串
  ),
  // bibliography: none, // 不渲染参考文献页（正文含 @cite 时勿置 none）
  appendix: [
    附录是学位论文主体的补充，并不是必需的。

    =
    附录编号依次编为附录A、附录B。附录标题各占一行，按一级标题编排。每一个附录一般应另起一页编排，如果有多个较短的附录，也可接排。
  ],
  acknowledgement: [
    致谢是作者对该文章的形成作过贡献的组织或个人予以感谢的文字记载，语言要诚恳、恰当、简短。致谢内容可以包括但不限于：国家科学基金、资助研究工作的奖学金基金、合同单位、资助或支持的企业、组织或个人；协助完成研究工作和提供便利条件的组织或个人；在研究工作中提出建议和提供帮助的人；给予转载和引用权的资料、图片、文献、研究和调查的所有者；其他应感谢的组织和个人。
  ],
  // —— 成果页（仅研究生）：bib 模式与手动模式二选一 ——
  // bib 模式（默认）：读取 graduate/achievements.bib，按 GB/T 7714 渲染、从 [1] 连续编号；
  //   achievements-bibliography: none 可整页关闭成果页。
  // 手动模式：给 achievements 传 content 数组，每个元素是一条成果的完整著录文本；
  //   条目原样输出、自动编号 [1][2]…，适合专利、获奖、项目等不便写成 bib 条目的成果。
  //   传入后 achievements-bibliography 被忽略。
  // achievements: (
  //   [航小天, 李四. 面向学位论文的智能排版方法研究[J]. 计算机学报, 2026, 49(1): 1-12.], // 期刊论文
  //   [航小天. 一种学位论文排版辅助装置: 中国, CN202610000000.0[P]. 2026-01-01.],       // 专利
  //   [航小天. 省级科技进步奖: 一等奖. 2026.],                                        // 获奖等自由形式条目同样原样照排
  // ),
  // scan-declaration: none, // 不显示签字声明；默认 auto 显示内置 graduate/figures/硕博论文签字版声明.pdf
)

= 图、表、公式、算法示例

== 图示例

=== 单张图

可以使用 `capfig()` 来创建图，支持图标题、标签等功能。如@test 所示。

#capfig(
  image("figures/QQ交流群.png", width: 25%),
  caption: [图片测试],
  label: <test>,
)

=== 多张图

可以使用 `capsubfig()` 来创建多子图，支持子图标题、标签，以及总图标题和标签。下面是两列的两张图示例，以及两列的四张图示例。子图也可以直接引用，如@fig-sub1。

#capsubfig(
  (
    (content: image("figures/QQ交流群.png", width: 45%), subcaption: [第一个子图说明], label: <fig-sub1>),
    (content: image("figures/QQ交流群.png", width: 45%), subcaption: [第二个子图说明], label: <fig-sub2>),
  ),
  columns: 2,
  caption: [总图标题],
  label: <fig-main>,
)

#capsubfig(
  (
    (content: image("figures/QQ交流群.png", width: 38%), subcaption: [第一个子图说明], label: <fig-sub3>),
    (content: image("figures/QQ交流群.png", width: 38%), subcaption: [第二个子图说明], label: <fig-sub4>),
    (content: image("figures/QQ交流群.png", width: 38%), subcaption: [第三个子图说明], label: <fig-sub5>),
    (content: image("figures/QQ交流群.png", width: 38%), subcaption: [第四个子图说明], label: <fig-sub6>),
  ),
  columns: 2,
  caption: [总图标题],
  label: <fig-2x2>,
  placement: top
)

== 表示例

=== 三线表示例

可以使用 `captab()` 来创建表格，支持表格标题、标签、列宽、横线等功能。下面是一个简单的三线表示例@timing-tlt，以及一个复杂的三线表示例@composite-performance。

可以使用 `placement` 参数来设置表格位置，支持 `none`、 `top`、`bottom` 和 `auto`。其中，`none` 是默认值，表示位于本来的位置；`auto` 只是 `top` 和 `bottom` 的简单增强版，会自动选择到顶部/底部。

#captab(
  caption: [三线表标题],
  label: <timing-tlt>,
  placement: top,
)[
  | t   | 1    | 2    | 3    |
  | --- | ---- | ---- | ---- |
  | y   | 0.3s | 0.4s | 0.8s |
]

#captab(
  caption: [复杂三线表示例：聚合物基复合材料的性能],
  label: <composite-performance>,
  hlines: (2,),   // 额外线条
)[
  | 材料           | 碳/环氧 | <    | 玻璃/环氧 | <    |
  | ^              | 纵向    | 横向 | 纵向      | 横向 |
  | 模量，GPa      | 181     | 10.3 | 38.6      | 8.3  |
  | 压缩强度，MPa  | 1500    | 246  | 610       | 118  |
  | 拉伸强度，MPa  | 1500    | 40   | 1062      | 31   |
]

=== 续表示例

可以通过 `breakable` 参数来设置表格是否允许分页，默认为 `false`。可以通过 `size` 参数来设置表格内文字的字号，默认为五号字体。

#captab(
  caption: [三线表标题],
  label: <timing>,
  breakable: true,
  size: zh(5.5),  // 手动设置为小五号
)[
  | t   | 1    | 2    | 3    |
  | --- | ---- | ---- | ---- |
  | a   | 0.3s | 0.4s | 0.8s |
  | b   | 0.3s | 0.4s | 0.8s |
  | c   | 0.3s | 0.4s | 0.8s |
  | d   | 0.3s | 0.4s | 0.8s |
  | e   | 0.3s | 0.4s | 0.8s |
  | f   | 0.3s | 0.4s | 0.8s |
]

== 公式示例

可以像 Markdown 一样写行内公式 $x + y$。

引用数学公式需要加上 `eqt:` 前缀，如@eqt:energy-mass。

如果需要在公式下方给出变量含义说明，可以使用 `equation-note` ：

$ E = m c^2 $ <energy-mass>
#equation-note[$E$ 为能量，$m$ 为质量，$c$ 为光速。]

== 算法示例

下面给出采用单独算法编号的三线表风格算法示例，见@binary-search。

#algorithm(
  title: [二分查找算法],
  {
    Assign[left][$0$]
    Assign[right][len(A) - 1]
    While(
      [$"left" <= "right"$],
      {
        Assign[mid][$floor(("left" + "right") / 2)$]
        IfElseChain(
          [$A_"mid" = "target"$],
          { Return[mid] },
          [$A_"mid" < "target"$],
          { Assign[left][$"mid" + 1$] },
          { Assign[right][$"mid" - 1$] },
        )
      },
    )
    Return[$-1$]
  },
) <binary-search>

= 参考文献引用示例

可以像这样引用参考文献@周融2003，引用两个的文献 #multicite("图书馆", "李大伦1998")，引用三个以上的文献 #multicite(
  "伍蠡甫",
  "张筑生",
  "冯西桥1998",
  "姜锡洲",
  "gbt16159-1996",
  "科学技术期刊管理办法",
  "中国大学学报论文文摘",
  "DUBAR2013--",
  "FOURNEY",
)。

== 二级标题
=== 三级标题
==== 四级标题
===== 五级标题
目前模板支持五级标题，不支持六级标题
