#import "/template.typ": Assign, Else, For, If, Return, algorithm, capfig, capsubfig, captab, equation-note, multicite, zh

= 语义先验引导的低幻觉生成式通用语音增强

上一章介绍了自监督语音表征在超轻量级声学回声消除训练中的应用。本章讨论同时包含噪声、混响、削波和带宽受限等失真的通用语音增强问题。在声学线索不足时，生成式模型可能改变输入语音的内容。为此，本章提出两阶段方法 SenSE，以语义标记引导流匹配重建，并通过双路掩码训练支持推理时使用可选的同说话人参考语音。

== 引言

在真实复杂声学环境中，采集到的语音信号往往同时遭受背景噪声、房间混响、硬件或链路引起的信号削波以及低采样率导致的带宽受限等多种失真叠加。与传统面向单一加性噪声的语音降噪不同，通用语音增强（Universal Speech Enhancement, USE）致力于通过单一统一模型同时消除上述多种类型的声学失真，恢复清晰、自然且高可懂度的目标语音 #multicite("liu2022voicefixer", "zhang2025anyenhance", "kang2025llaseg1", "zhang2025pguse")。

判别式语音增强方法通常学习从退化语音到干净语音的映射 #multicite("hu2020dccrn", "fu2022uformer", "rong2024gtcrn", "wang2023tfgridnet")。在低信噪比、强混响或高频信息缺失的条件下，目标语音的细节难以从观测中恢复，基于逐点回归的方法可能产生过平滑。生成式方法通过建模干净语音的分布，为恢复较自然的声学结构提供了另一种途径 #multicite("tai2023dose", "wang2024selm", "yao2025gense", "zhang2025anyenhance")。

语音增强还要求输出保留原有内容和说话人特征。在失真较强时，生成结果可能出现错词、漏词或额外音节等内容偏差，本文将这类偏差称为语义幻觉。基于离散标记的方法在标记预测阶段可能引入错误 #multicite("kang2025llaseg1", "yao2025gense", "zhang2025anyenhance")，基于扩散或流匹配的连续生成方法也可能因输入声学条件不足而偏离原语音内容 #multicite("lu2022cdiffuse", "richter2023sgmse", "wang2025flowse")。感知质量、内容一致性和说话人相似度因此需要分别评价。

本章提出语义先验引导的通用语音增强框架 SenSE（Semantic-Aware High-Fidelity Universal Speech Enhancement）。第一阶段预测干净语音的离散语义标记，第二阶段用该标记引导基于流匹配的连续声学重建。双路掩码分别作用于干净语音和退化语音的梅尔谱，以促进模型利用语义条件，并为参考语音推理提供训练条件。本章在四个测试集上评估增强效果，并通过消融实验考察语义引导与退化掩码的作用。

== 相关工作

通用语音增强与生成式语音建模融合了前端信号复原、离散语音表征学习与连续概率流生成等多领域技术。本节依次围绕通用语音增强的判别式与生成式范式演进、离散语音标记与语音语言模型，以及流匹配在语音生成与增强中的应用三个方向综述国内外代表性工作，进一步明确本章显式语义引导架构的切入点。

=== 通用语音增强与判别式/生成式范式演进

早期深度语音增强研究多聚焦于加性噪声消除，代表性判别式架构包括 DCCRN @hu2020dccrn、Uformer @fu2022uformer、GTCRN @rong2024gtcrn 和 TF-GridNet @wang2023tfgridnet。通用语音增强把任务扩展至噪声、混响、削波和带宽受限等多种失真。VoiceFixer @liu2022voicefixer 采用分析和声码器合成两级架构处理多种失真，PGUSE @zhang2025pguse 将预测式前端与生成式后端结合。

生成式方法包括采用扩散或得分匹配的 CDiffuSE @lu2022cdiffuse、SGMSE+ @richter2023sgmse 和 DOSE @tai2023dose。此类方法通过迭代采样重建语音，采样步数影响推理开销。在强失真条件下，输出的内容一致性仍需单独评估。

=== 离散语音标记与语音语言模型

将语音表示为离散标记后，可以使用语言模型进行序列建模。常见量化方法包括向量量化（VQ-VAE @vandenoord2017vqvae）和有限标量量化（FSQ @mentzer2024fsq）。EnCodec @defossez2022encodec 以波形重建为目标提取声学标记。CosyVoice @du2024cosyvoice 提出的 $S^3$ Tokenizer 将量化模块置于语音识别编码器中，可借助 SenseVoice @an2024funaudiollm 等识别模型的监督学习内容相关标记。

SELM @wang2024selm 将语音增强建模为离散标记间的映射。GenSE @yao2025gense 分层建模语义标记和声学标记，LLaSE-G1 @kang2025llaseg1 使用 LLaMA 骨干处理多种增强任务，AnyEnhance @zhang2025anyenhance 结合掩码生成、提示引导和自评机制。本章采用离散语义标记描述语音内容，以连续流匹配模型重建声学细节。

=== 流匹配在语音生成与增强中的应用

条件流匹配（Conditional Flow Matching, CFM）@lipman2022flow 通过回归预先构造的条件速度场学习分布间的映射，生成阶段求解由学习到的速度场定义的常微分方程。Voicebox @le2023voicebox 与 F5-TTS @chen2025f5tts 将流匹配用于语音生成，FlowSE @wang2025flowse 将其用于梅尔谱域语音增强。本章在退化梅尔谱之外加入显式语义标记，以提供与声学观测互补的内容信息。

== 理论基础

为清晰阐释 SenSE 两阶段框架的数学原理，本节对本章所依托的两项核心基础理论——监督离散语音语义量化理论与条件流匹配最优传输理论——进行系统推导与分析。

=== 监督离散语音语义标记理论

将连续高维语音编码序列离散化为有限词表上的符号序列，是连接语音信号处理与自回归语言模型的关键桥梁。传统向量量化变分自编码器（VQ-VAE）@vandenoord2017vqvae 维护一个包含 $K$ 个嵌入向量的显式码本 $cal(E) = {bold(e)_1, dots, bold(e)_K} subset RR^D$，对编码器输出的连续帧向量 $bold(h)_t in RR^D$ 执行最近邻查找：

$ q(bold(h)_t) = bold(e)_(k^*), quad k^* = arg min_(k in {1, dots, K}) || bold(h)_t - bold(e)_k ||_2, $ <eq-vq-lookup>
#equation-note[$bold(h)_t$ 为编码器第 $t$ 帧的连续隐状态，$bold(e)_(k^*)$ 为量化后的离散码字向量。训练中采用直通估计器（Straight-Through Estimator, STE）绕过不可微的 $arg min$ 算子，并附加码本承诺损失 $|| "sg"[bold(h)_t] - bold(e)_(k^*) ||_2^2 + beta || bold(h)_t - "sg"[bold(e)_(k^*)] ||_2^2$。]

在使用显式码本的向量量化中，部分码字可能长期未被选中。有限标量量化（FSQ）@mentzer2024fsq 将编码特征投影至低维空间 $bold(u)_t in RR^d$，随后对各维应用有界映射与标量量化。以 $Q_i$ 表示第 $i$ 维量化算子，可以写成：

$ tilde(u)_(t, i) = Q_i(u_(t, i)), quad |cal(V)| = product_(i=1)^d L_i, $ <eq-fsq>
#equation-note[$Q_i$ 将第 $i$ 维特征映射到 $L_i$ 个预设离散等级之一，$|cal(V)|$ 是各维等级组合得到的词表容量。该容量与训练数据中实际出现的标记数量分别描述模型设计与使用情况。]

在 $S^3$ Tokenizer @du2024cosyvoice 中，量化模块置于语音识别编码器内，并利用识别目标进行有监督训练。得到的离散标记侧重语音内容，可作为 SASLM 的预测目标。第二阶段还结合退化语音的声学条件，以及可选的同说话人参考语音，补充语义标记中较少保留的声学信息。

=== 条件流匹配与最优传输概率路径理论

连续归一化流（Continuous Normalizing Flows, CNF）使用时变向量场 $v: [0, 1] times RR^d -> RR^d$ 定义常微分方程驱动的流映射 $phi_t$，其中 $v_t(bold(x)) = v(t, bold(x))$：

$ (d) / (d t) phi_t(bold(x)) = v_t(phi_t(bold(x))), quad phi_0(bold(x)) = bold(x), $ <eq-cnf-ode>
#equation-note[$phi_t$ 将 $t = 0$ 时刻的简单先验分布 $p_0 = cal(N)(0, bold(I))$ 沿概率密度路径 $p_t$ 连续推送至 $t = 1$ 时刻的目标数据分布 $p_1 approx q$。]

边际流匹配的训练目标涉及边际速度场 $u_t(bold(x))$，通常难以显式求取。Lipman 等人 @lipman2022flow 证明，在相应的正则条件下，可先基于目标样本 $bold(x)_1 tilde q$ 构造条件路径 $p_t(bold(x) | bold(x)_1)$ 及对应的条件速度场 $u_t(bold(x) | bold(x)_1)$。由这些可求的条件速度计算得到的流匹配损失，与边际流匹配损失具有相同的参数梯度：

$ cal(L)_("CFM")(theta) = EE_(t tilde cal(U)[0, 1], bold(x)_1 tilde q, bold(x) tilde p_t(bold(x) | bold(x)_1)) || v_theta(t, bold(x)) - u_t(bold(x) | bold(x)_1) ||_2^2, $ <eq-cfm-loss>
#equation-note[$v_theta(t, bold(x))$ 为由深度神经网络参数化的速度场估计器。]

对给定目标样本 $bold(x)_1$，可构造高斯条件路径 $p_t(bold(x) | bold(x)_1) = cal(N)(bold(x) | t bold(x)_1, (1 - (1 - sigma_("min")) t)^2 bold(I))$。当 $sigma_("min") -> 0$ 时，对给定的 $bold(x)_0$ 与 $bold(x)_1$，插值状态可写为 $bold(x)_t = (1 - t) bold(x)_0 + t bold(x)_1$，相应的条件速度为 $bold(x)_1 - bold(x)_0$。该线性路径用于构造训练目标。推理时，欧拉积分作用于模型学习到的速度场，本文实验采用 8 次函数评估。

推理阶段采用无分类器引导（Classifier-Free Guidance, CFG）@ho2022cfg 调整条件对速度预测的作用，并用 Sway 策略 @chen2025f5tts 设置非均匀时间网格：

$ tilde(v)_theta(t, bold(x)_t, bold(c)) = (1 + w) v_theta(t, bold(x)_t, bold(c)) - w v_theta(t, bold(x)_t, emptyset), $ <eq-cfg>
$ f_("sway")(u; s) = u + s (cos(pi / 2 u) - 1 + u), quad u in [0, 1], $ <eq-sway>
#equation-note[$w$ 为 CFG 引导强度（本文取 $w = 0.5$），$bold(c)$ 表示条件，$emptyset$ 表示置空条件；$s$ 为 Sway 采样偏置系数（本文取 $s = -1$）。在该设置下，均匀网格经过映射后在积分起始阶段更密集。]

== SenSE 模型架构与方法

本节先介绍两阶段架构，然后分别说明语义标记预测、条件流匹配、双路掩码训练，以及有无参考语音时的推理过程。

=== 整体两阶段框架概述

SenSE 将语音内容预测和声学特征重建分为两个阶段。@fig-sense-arch 沿用 SenSE 原论文图 1，两阶段的作用如下：

1. *第一阶段：语义感知语音语言模型（Semantic-Aware Speech Language Model, SASLM）*。音频编码器提取退化语音的连续嵌入，语义预测网络据此估计干净语音对应的离散语义标记。
2. *第二阶段：语义引导的流匹配语音增强模型*。该模型以第一阶段预测的语义标记、退化梅尔谱和可选的同说话人参考语音为条件，估计流匹配速度场。通过欧拉积分生成增强梅尔谱，再由预训练声码器生成语音波形。

#capfig(
  image("../figures/SenSE_overview.pdf", width: 100%),
  caption: [SenSE 两阶段语音增强架构],
  label: <fig-sense-arch>,
)

#pagebreak(weak: true)

=== 语义感知语音语言模型（SASLM）

SASLM 使用音频编码器提取退化语音的连续嵌入序列 $bold(e)_(1 dots n)$。自回归配置采用随机初始化的 LLaMA 架构，使用连续嵌入作为语义标记预测的条件。轻量化配置的结构差异见@tab-sense-config。

训练目标为 $S^3$ Tokenizer @du2024cosyvoice 从对应干净语音中提取的语义标记序列 $bold(s) = (s_1, dots, s_m)$。自回归配置将序列起始标记、连续语音嵌入、模态切换标记、干净语义标记和序列结束标记依次拼接，按下一个标记预测目标训练。给定语音嵌入后，内容标记的条件概率分解为：

$ p(bold(s) | bold(e)_(1 dots n)) = product_(k=1)^m p(s_k | s_1, dots, s_(k-1), bold(e)_(1 dots n)), $ <eq-sense-saslm>
#equation-note[$n$ 为退化语音的嵌入序列长度，$m$ 为干净语音的目标语义标记数。]

推理时，自回归配置以序列起始标记、退化语音嵌入和模态切换标记为前缀，通过逐步预测得到 $bold(z)_("gen")$，实验中关闭随机采样。SenSE\_tiny 使用纯编码器结构，在一次前向计算中预测语义标记。若提供同说话人的参考语音，则用 $S^3$ Tokenizer 提取参考语义标记 $bold(z)_("ref")$，并在第二阶段将其与预测标记拼接。

=== 语义引导的流匹配语音增强

第二阶段在条件流匹配（CFM）@lipman2022flow 中联合使用两类条件：退化梅尔谱提供可用的声学线索，预测语义标记为内容重建提供先验。提供参考语音时，模型还可利用其梅尔谱和语义标记。

第二阶段采用参考 F5-TTS @chen2025f5tts 的 DiT 骨干 @peebles2023dit，输出端包含最终调制层和线性投影层。下式说明 DiT 中零初始化自适应层归一化（adaLN-zero）的通用形式。时间条件嵌入用于产生缩放、偏置和残差门控参数，分别调节注意力与前馈分支：

$ bold(h)' = bold(h) + bold(alpha)_1 dot.o "MHSA"((1 + bold(gamma)_1) dot.o "LN"(bold(h)) + bold(beta)_1), $ <eq-dit-adaln1>
$ bold(h)_("out") = bold(h)' + bold(alpha)_2 dot.o "FFN"((1 + bold(gamma)_2) dot.o "LN"(bold(h)') + bold(beta)_2), $ <eq-dit-adaln2>
#equation-note[若两个残差门控向量初始化为零，即 $bold(alpha)_1 = bold(alpha)_2 = bold(0)$，则上述残差块在初始化时实现恒等映射。]

令干净与退化语音梅尔谱分别为 $bold(x)_1, bold(y) in RR^(F times T)$，对应干净语义标记为 $bold(z)$。对 $t tilde cal(U)[0, 1]$，构造加噪状态 $bold(x)_t = (1 - t) bold(x)_0 + t bold(x)_1$。由于标记序列与梅尔谱的帧数可能不同，先用填充标记将 $bold(z)$ 补齐至长度 $T$，再由 ConvNeXt V2 @woo2023convnextv2 编码。编码后的语义特征与梅尔谱具有相同的时间长度，可沿特征维拼接。

=== 双路掩码条件训练策略与参考语音推理机制

在联合条件训练中，部分退化梅尔谱仍包含可用于直接复原的时频线索，模型可能更多依赖声学条件。随机遮蔽退化梅尔谱的一部分，可让模型在部分声学线索缺失的情况下学习利用语义标记。

双路掩码条件训练如@fig-sense-mask 所示。分别采样二值时域掩码 $bold(m)_1$ 和 $bold(m)_2$，干净梅尔谱与退化梅尔谱的掩蔽比例分别取 $70%$–$100%$ 和 $50%$–$100%$。掩码值为 1 表示保留对应帧。模型以加噪状态、掩蔽后的干净与退化梅尔谱，以及经 ConvNeXt V2 编码的语义特征为输入。均方误差以干净梅尔谱掩蔽区域的速度作为目标，保留区域的目标速度取零：

$
cal(L)_("FM") = EE_(t, bold(x)_0, bold(x)_1) [& || v_theta ((1 - t) bold(x)_0 + t bold(x)_1, bold(m)_1 dot.o bold(x)_1, bold(m)_2 dot.o bold(y), bold(z)) \
& - (1 - bold(m)_1)(bold(x)_1 - bold(x)_0) ||_2^2 ],
$ <eq-sense-fm>
#equation-note[$bold(m)_1, bold(m)_2$ 分别为作用于干净语音与退化语音的二值时域掩码，$dot.o$ 表示逐元素乘积，$v_theta$ 为 DiT 条件速度场估计网络，$(1 - bold(m)_1)(bold(x)_1 - bold(x)_0)$ 为被掩蔽区域的目标最优传输速度场。]

#capfig(
  image("../figures/SenSE_cfm_training.pdf", width: 76%),
  caption: [SenSE 双路掩码条件训练],
  label: <fig-sense-mask>,
)

退化掩码用于降低模型对退化声学条件的依赖。干净语音掩码让模型在训练中接触部分可见的干净语音上下文，从而为推理时使用同说话人参考语音提供训练条件。后文分别考察移除退化掩码对训练结果的影响，以及推理时加入参考语音对增强结果的影响。

*统一推理流程*。给定长度为 $T_1$ 的退化梅尔谱 $bold(y)_("degraded") in RR^(F times T_1)$、预测语义标记 $bold(z)_("gen")$，以及可选的长度为 $T_2$ 的参考梅尔谱 $bold(x)_("ref") in RR^(F times T_2)$，将参考梅尔谱在尾部补零 $T_1$ 帧，将退化梅尔谱在前端补零 $T_2$ 帧。参考标记与预测标记拼接后用填充标记补齐至总长 $T_1 + T_2$。无参考语音时令 $T_2=0$，参考条件置零，退化梅尔谱直接输入。推理过程见@alg-sense。

#block(breakable: false)[
  #algorithm(
    title: [SenSE 统一流匹配推理算法],
    {
      Assign[输入][退化语音梅尔谱 $bold(y) in RR^(F times T_1)$，可选参考语音 $bold(x)_("ref") in RR^(F times T_2)$，ODE 步数 $N = 8$]
      Assign[阶段一（语义预测）][由 SASLM 预测语义标记 $bold(z)_("gen")$。自回归配置采用贪心解码，SenSE\_tiny 采用单次前向预测]
      If(
        [提供同说话人参考语音 $bold(x)_("ref")$（$T_2 > 0$）],
        {
          Assign[$bold(z)_("ref")$][利用 $S^3$ Tokenizer 提取参考语音语义标记]
          Assign[$bold(c)_("clean"), bold(c)_("deg")$][$[bold(x)_("ref"); bold(0)_(T_1)]$，$[bold(0)_(T_2); bold(y)]$；拼接语义序列 $bold(z) = [bold(z)_("ref"), bold(z)_("gen")]$ 并以 Filler 补齐至 $T_1 + T_2$]
        },
      )
      Else(
        {
          Assign[$bold(c)_("clean"), bold(c)_("deg")$][$bold(0)_(T_1)$，$bold(y)$；语义序列 $bold(z) = bold(z)_("gen")$ 以 Filler 补齐至 $T_1$]
        },
      )
      Assign[$bold(h)_z$][将 $bold(z)$ 输入 ConvNeXt V2 模块获得与梅尔谱对齐的语义特征]
      Assign[$bold(x)_0$][采样初始高斯噪声 $cal(N)(0, bold(I))$，按 Sway 分布 @eqt:eq-sway 生成时间网格 $0 = t_0 < t_1 < dots < t_N = 1$]
      For(
        [$k = 0, 1, dots, N - 1$],
        {
          Assign[$tilde(v)_k$][按 @eqt:eq-cfg 计算 CFG 速度场 $(1 + w) v_theta(t_k, bold(x)_(t_k), bold(c)_("clean"), bold(c)_("deg"), bold(h)_z) - w v_theta(t_k, bold(x)_(t_k), emptyset)$]
          Assign[$bold(x)_(t_(k+1))$][$bold(x)_(t_k) + (t_(k+1) - t_k) dot tilde(v)_k$]
        },
      )
      Assign[$hat(bold(x))$][截取 $bold(x)_(t_N)$ 后 $T_1$ 帧增强梅尔谱，经预训练声码器（BigVGAN / Vocos）重建高保真语音波形]
      Return[增强语音波形]
    },
  ) <alg-sense>
]

== 实验设置

本节介绍训练语料与失真仿真、四个测试集、模型配置与训练参数，并说明对比方法和评估指标。

=== 训练数据集、多失真仿真与测试基准

训练干净语料主要来自大规模开源多语种高质量数据集 Emilia @he2024emilia，本章从中筛选 DNSMOS 大于 3.40 的约 22,000 小时高纯净度语音用于训练 SenSE\_base 与 SenSE\_tiny 模型；用于消融实验的 SenSE\_small 模型采用 Interspeech 2020 DNS Challenge @reddy2020dns 提供的 1,400 小时干净语音进行训练。环境噪声库整合自 DEMAND、ESC-50 与 DNS Challenge（总时长约 700 小时），房间冲激响应（RIR）来自 openSLR26 与 openSLR28 @ko2017rir。训练期通过在线多失真仿真流水线构造配对退化语音，各类失真的触发概率与超参数范围汇总于@tab-sense-distort。

#captab(
  caption: [SenSE 训练数据仿真中的失真类型与参数配置],
  label: <tab-sense-distort>,
  columns: (2.4fr, 0.9fr, 2.3fr),
  align: (left, center, center),
  inset: (x: 0.45em, y: 0.45em),
)[
  | 失真类型 | 触发概率 | 参数范围 |
  | --- | --- | --- |
  | 加性噪声（Noise） | 0.90 | $"SNR" in [-10, 10] "dB"$ |
  | 混响（Reverberation） | 0.50 | 随机 RIR 卷积 |
  | 削波（Clipping） | 0.25 | 削波阈值 $in [0.05, 0.90]$ |
  | 带宽受限（Bandwidth Limitation） | 0.50 | 采样带宽 $in {2, 4, 8, 16, 22.05} "kHz"$ |
]

本章使用以下四个测试集，涵盖常规降噪、低信噪比降噪和通用语音复原：
1. *DNS Challenge no-reverb*：官方无混响语音降噪测试集，用于衡量标准加性噪声场景下的基础增强性能；
2. *DNS Challenge HardSet*：基于官方无混响测试集干净语音与噪声，在极端低信噪比 $(-5, 0) "dB"$ 范围内重新随机混合构建的高难度强噪声测试集，专门检验模型在强退化下的抗语义幻觉能力；
3. *DNS Challenge GSR*：对 DNS 测试集干净语音施加@tab-sense-distort 中的多失真复合仿真流水线并混合噪声构建的通用语音复原（General Speech Restoration, GSR）测试集；
4. *VCTK GSR*：基于 VCTK 干净语料结合训练期未见噪声与未见 RIR 经复合失真仿真构建的域外通用语音复原测试集（共 167 条测试样本），同时用于评估可选参考语音对说话人音色保真度的增益。

=== 多尺度模型配置与训练超参数

为系统探索所提框架的性能上限与低算力部署潜力，本章设计了三种不同参数规模的模型变体，核心结构配置如@tab-sense-config 所示。其中，SenSE\_base 采用 Whisper-large-v3 编码器与大尺度 LLaMA/DiT 骨干以探索性能上限；SenSE\_small 用于高效开展架构与训练策略消融分析；SenSE\_tiny 面向低算力预算场景，其第一阶段采用纯编码器（Encoder-only）结构实现单步前向语义标记预测，并搭配轻量化 Vocos 声码器大幅降低推理延迟。

#captab(
  caption: [SenSE 三种规模模型的核心结构配置],
  label: <tab-sense-config>,
  columns: (1.2fr, 1.5fr, 1.5fr, 1.5fr, 1.0fr),
  align: (left, center, center, center, center),
  inset: (x: 0.4em, y: 0.45em),
)[
  | 模型版本 | 音频编码器 | SASLM \ (维度, 层数, 头数) | DiT Blocks \ (维度, 层数, 头数) | 声码器 |
  | --- | --- | --- | --- | --- |
  | SenSE\_base | Whisper-large-v3 | 1536, 20, 16 | 1024, 22, 16 | BigVGAN |
  | SenSE\_small | Conformer | 1024, 6, 16 | 768, 18, 12 | BigVGAN |
  | SenSE\_tiny | Whisper-small | 256, 16, 4 | 768, 12, 8 | Vocos |
]

所有 Whisper 编码器与声码器均加载官方开源预训练权重。在训练策略上，SenSE\_base 与 SenSE\_tiny 在 8 张 NVIDIA RTX 5880 Ada GPU 上完成训练：第一阶段 SASLM 采用 76,800 音频帧的批大小共训练 1.15M 步，并实施两步交替冻结微调——前 550K 步冻结音频编码器仅优化语言模型以稳定建立语义序列映射，后续步数冻结语言模型微调音频编码器以增强前端对强失真语音的抗噪适应性；第二阶段流匹配模型采用 153,600 音频帧的批大小训练 350K 步。SenSE\_small 在 8 张 NVIDIA RTX 4090 GPU 上以 147,200 音频帧的批大小分别训练两阶段各 300K 步。完整的训练与推理超参数配置汇总于@tab-sense-train。

#captab(
  caption: [SenSE 多尺度模型的训练与推理超参数设置],
  label: <tab-sense-train>,
  width: 92%,
  columns: (1.15fr, 1.85fr, 2fr),
  align: (center + horizon, left + horizon, center + horizon),
  size: zh(5.5),
  inset: (x: 0.55em, y: 0.48em),
  hlines: (
    (row: 4, stroke: 0.5pt + luma(150)),
    (row: 7, stroke: 0.5pt + luma(150)),
  ),
)[
  | 配置模块 | 参数名称 | 参数取值 |
  | --- | --- | --- |
  | 第一阶段 \ （SASLM） | 帧级批大小 / 总训练步数 | 76,800 帧 / 1.15M 步 |
  | ^ | 编码器冻结步数（交替微调） | 前 550K 步冻结编码器 \ 后阶段微调编码器 |
  | ^ | SenSE\_small 批大小 / 步数 | 147,200 帧 / 300K 步 |
  | 第二阶段 \ （流匹配） | 帧级批大小 / 总训练步数 | 153,600 帧 / 350K 步 \ （small 为 300K 步） |
  | ^ | 干净谱掩码（Clean Mask）比例 | $70% tilde.op 100%$ |
  | ^ | 退化谱掩码（Degrad Mask）比例 | $50% tilde.op 100%$ |
  | 优化与推理 | 优化器与峰值学习率 | AdamW，$7.5 times 10^(-5)$ \ （20K 步线性预热） |
  | ^ | ODE 求解器与函数评估步数 | 欧拉求解器（Euler ODE），NFE = 8 |
  | ^ | CFG 引导强度 / Sway 采样系数 | $w = 0.5$ / $s = -1$ |
]

=== 对比基线与多维度评估指标体系

本章采用七个对比模型，涵盖判别式方法（VoiceFixer @liu2022voicefixer、TF-GridNet @wang2023tfgridnet）、预测与生成混合方法（PGUSE @zhang2025pguse），以及生成式方法（GenSE @yao2025gense、FlowSE @wang2025flowse、LLaSE-G1 @kang2025llaseg1、AnyEnhance @zhang2025anyenhance）。VoiceFixer、GenSE、LLaSE-G1 与 FlowSE 使用官方预训练权重。TF-GridNet 与 PGUSE 使用 1,400 小时 DNS 干净语音重新训练，噪声和 RIR 数据与 SenSE\_base 相同。AnyEnhance 采用移除提示引导和自评模块的官方实现，并使用与 SenSE\_base 相同的训练数据重新训练。所有模型的增强输出统一重采样至 16 kHz。

本章从感知音质、内容一致性、说话人相似度和推理效率四个方面评估各模型：
- *感知语音质量*。采用 DNSMOS @reddy2021dnsmos 的综合质量分数 OVAL 和 NISQA @mittag2021nisqa。两者均为无参考感知质量估计指标。
- *内容一致性*。SpeechBERTScore @saeki2024speechbertscore 使用 HuBERT-base 特征衡量增强语音与参考干净语音的表征相似度。dWER 使用 Whisper-large-v3 @radford2023whisper 的转写衡量两者的词级内容差异。两项指标从不同角度反映语音内容的保留程度，其结果受所用表征模型或识别器影响。
- *说话人相似度*。使用基于 WavLM-large 的说话人验证模型 @chen2022wavlmsv 提取增强语音与参考干净语音的嵌入，以其余弦相似度作为 SIM-o。
- *推理效率*。报告模型参数量和 10 秒音频样例的实时率（RTF），即推理耗时与音频时长之比。

== 实验结果与分析

本节比较模型规模和推理效率，并分析四个测试集上的增强结果。随后，通过参考语音对照与两组消融实验考察模型的说话人相似度和训练表现，最后以典型样例展示局部声学变化。

=== 模型规模与推理效率分析

各模型的参数量与推理实时率（RTF）对比如@tab-sense-rtf 所示。

#captab(
  caption: [SenSE 与各对比基线模型的参数量与实时率（RTF）对比],
  label: <tab-sense-rtf>,
  width: 72%,
  columns: (1.8fr, 1.1fr, 1.0fr),
  align: (left, center, center),
  inset: (x: 0.5em, y: 0.42em),
  hlines: ((row: 7, stroke: 0.5pt + luma(120)),),
)[
  | 模型 | 参数量 | RTF↓ |
  | --- | --- | --- |
  | TF-GridNet | 8.0M | 0.071 |
  | PGUSE | 5.1M | 0.064 |
  | GenSE | 1092.9M | 2.031 |
  | LLaSE-G1 | 1895.6M | 0.049 |
  | FlowSE | 350.1M | 0.201 |
  | AnyEnhance | 366.2M | 1.300 |
  | *SenSE\_tiny* | *248.5M* | *0.049* |
  | *SenSE\_base* | 1571.3M | 1.122 |
]

@tab-sense-rtf 中，SenSE\_tiny 的参数量为 248.5M，是表中生成式模型里最小的。其 RTF 为 0.049，与 LLaSE-G1 并列最低，低于 FlowSE 的 0.201、PGUSE 的 0.064 和 TF-GridNet 的 0.071。SenSE\_tiny 的第一阶段采用纯编码器单次前向预测，第二阶段使用 Vocos 声码器。表中的 RTF 为整体测量结果。

SenSE\_base 的参数量增至 1571.3M，RTF 为 1.122。在该测量条件下，其推理耗时超过输入音频时长。两种配置分别提供了较低推理开销和较高模型容量，增强质量的差异将在下一节结合各测试集分析。

=== 语音降噪与通用语音复原多测试集性能对比

@tab-sense-main 汇总了四个测试集上未使用说话人参考语音的结果。采用采样的对比方法与 SenSE 均报告五组随机种子下的平均分数，以下分析依据表中的分数及差值。表中 D、G 和 D+G 分别表示判别式、生成式和混合方法，最优值用粗体标示，次优值用下划线标示。

#captab(
  caption: [SenSE 与基线模型的语音增强性能对比],
  label: <tab-sense-main>,
  breakable: false,
  continued-caption: false,
  width: 91%,
  columns: (1.48fr, 0.62fr, 1.1fr, 0.88fr, 1.36fr, 1.04fr, 0.86fr),
  align: (col, row) => if col == 0 and row != 0 { left } else { center },
  size: zh(5),
  inset: (x: 0.24em, y: 0.31em),
  fill: (col, row) => if row in (1, 11, 20, 27) { luma(244) },
)[
  | 模型 | 类型 | #box[DNSMOS↑] | NISQA↑ | #box[SpeechBERT] \ #box[Score↑] | dWER(%)↓ | SIM-o↑ |
  | --- | --- | --- | --- | --- | --- | --- |
  | #pad(y: 1pt, align(center)[*DNS Challenge no-reverb*]) | < | < | < | < | < | < |
  | VoiceFixer | D | 3.248 | 4.385 | 0.861 | 9.28 | 0.714 |
  | TF-GridNet | D | 3.312 | 4.332 | 0.930 | #underline[4.22] | *0.956* |
  | PGUSE | D+G | 3.333 | 4.661 | #underline[0.932] | 4.40 | #underline[0.942] |
  | GenSE | G | *3.425* | 4.672 | 0.838 | 20.08 | 0.285 |
  | FlowSE | G | 3.265 | 4.733 | 0.898 | 9.92 | 0.846 |
  | LLaSE-G1 | G | #underline[3.415] | 4.504 | 0.889 | 8.69 | 0.748 |
  | AnyEnhance | G | 3.406 | #underline[4.784] | 0.925 | 4.95 | 0.885 |
  | SenSE\_tiny | G | 3.375 | 4.757 | 0.929 | 4.85 | 0.890 |
  | *SenSE\_base* | G | 3.376 | *4.788* | *0.942* | *3.89* | 0.921 |
  | #pad(y: 1pt, align(center)[*DNS Challenge HardSet*]) | < | < | < | < | < | < |
  | VoiceFixer | D | 3.119 | 3.958 | 0.779 | 27.01 | 0.553 |
  | TF-GridNet | D | 3.146 | 3.974 | 0.844 | 12.00 | 0.813 |
  | PGUSE | D+G | 3.251 | 4.112 | 0.871 | 14.50 | *0.843* |
  | FlowSE | G | 2.940 | 4.057 | 0.799 | 29.38 | 0.684 |
  | LLaSE-G1 | G | 3.370 | 4.366 | 0.830 | 28.47 | 0.604 |
  | AnyEnhance | G | #underline[3.384] | #underline[4.817] | 0.876 | 15.48 | 0.778 |
  | SenSE\_tiny | G | *3.408* | 4.624 | #underline[0.879] | #underline[11.74] | 0.792 |
  | *SenSE\_base* | G | *3.408* | *4.873* | *0.915* | *8.93* | #underline[0.838] |
  | #pad(y: 1pt, align(center)[*DNS Challenge GSR*]) | < | < | < | < | < | < |
  | VoiceFixer | D | 3.285 | 4.003 | 0.817 | 18.13 | 0.553 |
  | TF-GridNet | D | 3.233 | 4.041 | 0.872 | #underline[7.36] | 0.767 |
  | PGUSE | D+G | 3.291 | 4.166 | 0.896 | 8.52 | *0.805* |
  | AnyEnhance | G | *3.396* | *4.847* | 0.896 | 12.25 | 0.779 |
  | SenSE\_tiny | G | 3.380 | 4.675 | #underline[0.908] | 8.10 | 0.783 |
  | *SenSE\_base* | G | #underline[3.388] | #underline[4.806] | *0.922* | *6.70* | #underline[0.797] |
  | #pad(y: 1pt, align(center)[*VCTK GSR*]) | < | < | < | < | < | < |
  | VoiceFixer | D | 2.976 | 4.009 | 0.887 | 8.30 | 0.681 |
  | TF-GridNet | D | 3.054 | 4.425 | 0.924 | 3.77 | #underline[0.855] |
  | PGUSE | D+G | 3.057 | 4.419 | 0.928 | 3.10 | *0.879* |
  | AnyEnhance | G | *3.128* | *4.756* | 0.924 | 4.62 | 0.795 |
  | SenSE\_tiny | G | 3.106 | 4.584 | #underline[0.933] | #underline[3.08] | 0.797 |
  | *SenSE\_base* | G | #underline[3.109] | #underline[4.726] | *0.943* | *1.79* | 0.824 |
]

根据@tab-sense-main，可以从以下几个方面比较各方法：

1. *感知语音质量*。SenSE\_base 在四个测试集上的 DNSMOS 和 NISQA 均高于表中 VoiceFixer、TF-GridNet 和 PGUSE 的对应结果。在 DNS no-reverb 和 HardSet 上，SenSE\_base 的 NISQA 分别为 4.788 和 4.873，均为表中最高值。在 DNS GSR 与 VCTK GSR 上，AnyEnhance 的 DNSMOS 和 NISQA 均略高于 SenSE\_base。
2. *内容一致性*。SenSE\_base 在四个测试集上的 SpeechBERTScore 最高、dWER 最低。以 HardSet 为例，SenSE\_base 的 dWER 为 8.93%，低于 AnyEnhance 的 15.48% 和 TF-GridNet 的 12.00%，分别相差 6.55 和 3.07 个百分点。DNS no-reverb 上，GenSE 的 DNSMOS 为 3.425，dWER 为 20.08%，说明较高的感知质量评分仍可能与较大的转写差异并存。
3. *说话人相似度*。SenSE\_base 在四个测试集上的 SIM-o 均高于该测试集所列的其他生成式基线。相较于判别式或混合方法，其表现随测试集而异。例如，HardSet 上的 SIM-o 为 0.838，低于 PGUSE 的 0.843；VCTK GSR 上的 SIM-o 为 0.824，低于 TF-GridNet 的 0.855 和 PGUSE 的 0.879。
4. *两种模型规模的比较*。SenSE\_tiny 在四个测试集上的 SpeechBERTScore、dWER 和 SIM-o 均优于 AnyEnhance，但 DNSMOS 和 NISQA 的相对排序随测试集而变化。与 SenSE\_tiny 相比，SenSE\_base 在 HardSet 上的 dWER 从 11.74% 降至 8.93%，SIM-o 从 0.792 提高至 0.838，DNSMOS 均为 3.408。两种配置在声学编码器、语义预测网络和声码器上均有差异，因此这一对比反映的是整体配置差异。

=== 参考语音提示对说话人保真度的影响

本实验在 VCTK GSR 测试集上为每条待增强语音选取同一说话人的另一条干净语音作为参考。对比有无参考语音的结果见@tab-sense-ref。

#captab(
  caption: [VCTK GSR 测试集上引入参考语音提示的效果对比],
  label: <tab-sense-ref>,
  columns: (2.0fr, 0.95fr, 0.95fr, 1.35fr, 1.05fr, 0.95fr),
  align: (left, center, center, center, center, center),
  inset: (x: 0.4em, y: 0.45em),
)[
  | 模型配置 | DNSMOS↑ | NISQA↑ | SpeechBERT \ Score↑ | dWER(%)↓ | SIM-o↑ |
  | --- | --- | --- | --- | --- | --- |
  | SenSE（无参考语音） | *3.109* | 4.726 | 0.943 | *1.79* | 0.824 |
  | SenSE（含参考语音） | 3.108 | *4.728* | *0.947* | 1.84 | *0.873* |
]

如@tab-sense-ref 所示，引入同说话人参考语音后，SIM-o 由 0.824 提高至 0.873，增加了 0.049。DNSMOS 从 3.109 变为 3.108，NISQA 从 4.726 变为 4.728，SpeechBERTScore 从 0.943 提高至 0.947，dWER 从 1.79% 上升至 1.84%。在此测试设置下，参考语音带来的主要变化是说话人相似度的提高，其余指标的变化幅度较小。

=== 语义引导与双路掩码策略消融分析

本节在 SenSE\_small 配置上进行两项消融。SenSE w/o semantic guidance 移除第一阶段 SASLM，并从流匹配条件中去掉语义标记；SenSE w/o degrad mask 取消流匹配训练中对退化梅尔谱的掩码。@fig-sense-ablation 给出 4 千至 3 万次更新期间的三项指标。

#capfig(
  grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 0.7%,
    image("../figures/dns_curve_3.pdf", width: 100%),
    image("../figures/sbs_curve_3.pdf", width: 100%),
    image("../figures/sim_curve_3.pdf", width: 100%),
  ),
  caption: [SenSE 消融实验曲线],
  label: <fig-sense-ablation>,
)

从@fig-sense-ablation 的评测点可以观察到以下趋势：
1. *语义引导*。完整模型在图示更新步的 DNSMOS 和 SpeechBERTScore 均高于移除语义引导的配置。SIM-o 在 4 千次更新时低于该配置，从 8 千次更新起则高于该配置。该结果支持语义条件在本实验中对内容一致性指标的贡献。
2. *退化掩码*。与取消退化掩码的配置相比，完整模型早期的 SpeechBERTScore 和 SIM-o 较低。训练中后期，完整模型的 DNSMOS 和 SpeechBERTScore 超过该配置，SIM-o 差距逐步缩小，在 3 万次更新时两者接近。该消融反映了不同指标在训练过程中的变化。

=== 不同失真场景下的鲁棒性与样例可视化分析

结合@tab-sense-main，以下分别分析低信噪比和复合失真条件下的结果，并以演示样例补充说明语谱变化。
- *低信噪比语音降噪*。对比 DNS no-reverb 与基于该测试集重新混合构建的 HardSet，SenSE\_base 的 dWER 由 3.89% 增至 8.93%，上升 5.04 个百分点。FlowSE 和 LLaSE-G1 的 dWER 分别上升 19.46 和 19.78 个百分点，AnyEnhance 上升 10.53 个百分点。在这组测试中，SenSE\_base 的 dWER 随信噪比降低的增幅小于上述三个基线。
- *未见噪声与房间响应条件下的复原*。在使用未见噪声和 RIR 构建的 VCTK GSR 测试集上，SenSE\_base 的 SpeechBERTScore 为 0.943，dWER 为 1.79%。同一测试集上，AnyEnhance 和 TF-GridNet 的 dWER 分别为 4.62% 和 3.77%。DNS GSR 与 VCTK GSR 的语料和失真配置存在差异，以上比较均基于同一测试集内的结果。

@fig-sense-case 选取 #link("https://stellanli.github.io/SenSE-demo/")[SenSE Demo] 中不同失真类型的样例 1、4 和 7，依次展示蝉鸣与宽带噪声、削波与机器噪声、带宽受限叠加强混响与鸟鸣三种场景。每行从左至右依次为退化语音、SenSE 增强语音和干净语音。

#capfig(
  image("../figures/fig3_sense_demo_examples.png", width: 100%),
  caption: [不同失真场景的语音增强语谱图对比],
  label: <fig-sense-case>,
)

在子图 (a) 中，退化输入中连续分布的高亮背景在增强后减弱。在子图 (b) 中，增强后的部分谐波条纹更加清晰。在子图 (c) 中，退化语谱图中成组出现的高频窄带条纹在增强后明显减弱。语谱图用于观察这些局部声学变化，语义一致性的比较以@tab-sense-main 的评价指标为依据。

== 本章小结

本章介绍了两阶段通用语音增强框架 SenSE。第一阶段从退化语音预测离散语义标记，第二阶段利用这些标记和声学条件进行流匹配重建。双路掩码训练分别作用于干净和退化梅尔谱，并为推理阶段使用可选参考语音提供了训练条件。在四个测试集上，SenSE\_base 取得了表中最优的 SpeechBERTScore 和 dWER，感知质量和说话人相似度的排序随测试集变化。SenSE\_tiny 的 RTF 为 0.049，低于 SenSE\_base 的 1.122。在 VCTK GSR 上，引入同说话人参考语音后，SIM-o 由 0.824 提高至 0.873。消融结果补充说明了语义条件和退化掩码对不同指标的影响。

第二章和本章分别考察了语义表征在声学回声消除训练和生成式语音增强中的作用。下一章转向多说话人长对话，研究语音分离与识别的联合优化。
