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
    class-no: "TN912.3",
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

      （1）提出一种基于自监督语义表征约束的超轻量级声学回声消除方法 EchoFree。该方法采用线性滤波与神经后置滤波级联的结构，在分块频域自适应卡尔曼滤波估计线性回声的基础上，于 Bark 尺度谱域预测频带增益以抑制残余回声；并设计两阶段优化策略：先以冻结的 WavLM 模型逐层嵌入的均方误差作为表征约束，再以 Bark 域增益损失为主导进行微调，使语义表征仅参与训练而不增加推理开销。模型参数量仅 278K、算力 30 MMACs/s，在 ICASSP 2023 AEC Challenge 盲测集上，远端单讲 EchoMOS 达 4.20、近端单讲 DegMOS 达 3.27、双讲 EchoMOS/DegMOS 为 3.88/3.53，与 DeepVQE-S 相比，两项单讲评分较高，两项双讲评分较低，参数量和计算量分别约为其三分之一和十分之一。

      （2）提出一种语义先验引导的低幻觉生成式通用语音增强方法 SenSE。该方法采用两阶段框架：第一阶段以语音语言模型建模语义先验，将退化语音映射为干净语音的语义标记序列；第二阶段以语义标记、退化语音与参考语音为条件，通过 flow matching 生成增强语音，并设计双路掩码条件训练策略，迫使模型依赖语义信息补全被掩蔽区域，从而缓解语义幻觉。在无参考语音的设置下，SenSE-base 在 DNS Challenge 无混响测试集上的 dWER 为 3.89%、SpeechBERTScore 为 0.942，在低信噪比 HardSet 上的 dWER 为 8.93%。

      （3）面向长对话场景提出一种可变说话人数目的语音分离与识别联合优化方法 FlexSep。构建了包含语音活动检测打标、相似说话人采样与高效存储的多说话人数据仿真链路；在分离网络中引入自回归 Attractor 模块，同时预测说话人数量与说话人表征，并通过 FiLM 调制实现可变数目语音分离，与说话人日志任务联合训练；采用仿真数据预训练与实录数据 MixIT 微调相结合的训练策略；进一步以 AuT 中间层表征与 Qwen3-ASR 的识别输出为语义级监督，探索分离与识别的联合微调方式。在 Libri2Mix 测试集上，相比常规的“分离—识别”级联方案，所提方法的识别词错误率相对下降 22.8%。

      上述工作分别从训练期语义表征约束、生成过程语义先验引导与识别语义反馈三个层面，构建了语义约束下的语音增强与分离方法体系，对智能座舱、机内通话、远程会议等场景具有较好的应用价值。
    ],
    keywords: ("语音增强", "语音分离", "语义表征", "声学回声消除", "生成式模型"),
    funding: none, // 如需填写基金/企业项目支持，请替换为字符串
  ),
  abstract-en: (
    content: [
      In real-world speech interaction systems, speech is often degraded by ambient noise, reverberation, acoustic echo, and overlapping speakers, which substantially reduces speech quality and intelligibility and further degrades downstream tasks such as automatic speech recognition (ASR). Recent advances in self-supervised speech models and speech language models provide rich high-level semantic representations, making it possible to move speech enhancement and separation from low-level acoustic modeling toward semantic-level modeling. However, existing approaches still face three challenges: achieving competitive echo suppression on resource-constrained devices while satisfying low-latency and low-complexity requirements; mitigating semantic hallucination in generative speech enhancement under severe distortions, where the enhanced speech is inconsistent with the original content; and handling long-conversation multi-speaker scenarios with an unknown number of speakers and heavy overlap, where separation systems struggle to consistently improve downstream recognition.

      To address these problems, this thesis takes semantic representation constraint as the central thread and investigates speech enhancement and speech separation. The main contributions are as follows:

      (1) An ultra-lightweight acoustic echo cancellation method, EchoFree, constrained by self-supervised semantic representations. It cascades linear filtering with a neural post-filter that predicts Bark-scale band gains to suppress residual echo, and adopts a two-stage optimization strategy: the frozen WavLM layer-wise embeddings are first used as a representation constraint, followed by fine-tuning dominated by the Bark-domain gain loss, so that semantic representations are used only during training and incur no additional inference cost. With only 278K parameters and 30 MMACs/s, on the blind test set of the ICASSP 2023 AEC Challenge it achieves an EchoMOS of 4.20 for far-end single-talk, a DegMOS of 3.27 for near-end single-talk, and 3.88/3.53 for double-talk. It scores higher than DeepVQE-S on the two single-talk metrics and lower on both double-talk metrics, using about one-third of the parameters and one-tenth of the computation.

      (2) A semantic-prior-guided generative universal speech enhancement method, SenSE, with reduced hallucination. It adopts a two-stage framework: in the first stage, a speech language model captures semantic priors and maps degraded speech to the semantic token sequence of clean speech; in the second stage, flow matching generates the enhanced speech conditioned on semantic tokens, degraded speech, and optional reference speech. A dual-path masked conditioning strategy forces the model to rely on semantic information to infer the masked regions, thereby alleviating semantic hallucination. Without reference speech, SenSE-base achieves a dWER of 3.89% and a SpeechBERTScore of 0.942 on the DNS Challenge no-reverb test set, and a dWER of 8.93% on the low-SNR HardSet.

      (3) A variable-speaker speech separation and recognition joint optimization method, FlexSep, for long-conversation scenarios. A multi-speaker data simulation pipeline is constructed, including voice activity detection labeling, similar-speaker sampling, and efficient WebDataset storage. An autoregressive attractor module is introduced into the separation network to predict both the number of speakers and their representations, which are injected via FiLM modulation to support variable-speaker separation, and the module is trained jointly with speaker diarization. Training combines simulated-data pre-training with MixIT fine-tuning on real recordings. Furthermore, intermediate-layer representations of AuT and the output of Qwen3-ASR are used as semantic-level supervision to explore joint fine-tuning of separation and recognition. On the Libri2Mix test set, the proposed method reduces the word error rate by 22.8% relative to the conventional cascade of separation and recognition.

      The above works construct a semantic-constrained framework for speech enhancement and separation from three perspectives: training-time semantic representation constraints, generative semantic prior guidance, and recognition-level semantic feedback. The results are of practical value for intelligent cockpits, in-cabin communication, and online meetings.
    ],
    keywords: ("speech enhancement", "speech separation", "semantic representation", "acoustic echo cancellation", "generative model"),
    funding: none, // 如需填写基金/企业项目支持，请替换为字符串
  ),
  // bibliography: none, // 不渲染参考文献页（正文含 @cite 时勿置 none）
  appendix: none, // 如后续需要附录，可改为内容块 [...]
  acknowledgement: [
    // TODO: 撰写致谢内容（感谢导师谢磊教授、企业导师贾大炜正高、ASLP 实验室同门、实习团队以及家人朋友等）
    时光荏苒，硕士阶段的学习与科研生活即将画上句号。在此，谨向在论文选题、实验研究与撰写过程中给予我悉心指导和热情帮助的导师、同门、实习团队以及家人致以最诚挚的谢意。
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

#include "chapters/ch1_intro.typ"
#include "chapters/ch2_echofree.typ"
#include "chapters/ch3_sense.typ"
#include "chapters/ch4_separation.typ"
#include "chapters/ch5_conclusion.typ"
