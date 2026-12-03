#!/usr/bin/env python3
"""生成课程设计报告所需插图（架构图、顶层与第一层数据流图、标准 Chen 氏概念 E-R 图）。

仅依赖 Pillow，输出高清 PNG 到 docs/report/figures/。
"""
import math
import os

from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(__file__), "..", "docs", "report", "figures")
OUT = os.path.abspath(OUT)
os.makedirs(OUT, exist_ok=True)

FONT = "/System/Library/Fonts/Supplemental/Arial Unicode.ttf"
S = 2  # 2x 超采样抗锯齿

INK = "#1E293B"
MUTED = "#64748B"
LINE = "#64748B"
BORDER = "#CBD5E1"
HEAD = "#1F5F4B"
HEAD2 = "#9A3412"
FILL = "#FFFFFF"
ENTITY_FILL = "#ECFDF5"
ENTITY_BORDER = "#1F5F4B"
DIAMOND_FILL = "#FFF7ED"
DIAMOND_BORDER = "#C2410C"
ATTR_FILL = "#F8FAFC"
ATTR_BORDER = "#94A3B8"
PILL = "#FEF3C7"
PILL_INK = "#92400E"
STORE = "#ECFDF5"


def f(size):
    return ImageFont.truetype(FONT, int(size * S))


def canvas(w, h, bg="#FFFFFF"):
    img = Image.new("RGB", (w * S, h * S), bg)
    return img, ImageDraw.Draw(img)


def save(img, w, h, name):
    img = img.resize((w, h), Image.LANCZOS)
    path = os.path.join(OUT, name)
    img.save(path, "PNG")
    print("saved", path)


def text(d, xy, s, size=13, fill=INK, anchor="la"):
    if "\n" in s:
        d.multiline_text(
            (xy[0] * S, xy[1] * S), s, font=f(size), fill=fill,
            anchor=anchor, align="center", spacing=5 * S,
        )
    else:
        d.text((xy[0] * S, xy[1] * S), s, font=f(size), fill=fill, anchor=anchor)


def measure(d, s, size):
    font = f(size)
    return max(d.textlength(line, font=font) for line in s.split("\n")) / S


def center_text(d, box, s, size=13, fill=INK):
    x = (box[0] + box[2]) / 2
    y = (box[1] + box[3]) / 2
    text(d, (x, y), s, size, fill, anchor="mm")


def rrect(d, box, r=8, fill=FILL, outline=BORDER, width=1.4):
    d.rounded_rectangle(
        [box[0] * S, box[1] * S, box[2] * S, box[3] * S],
        radius=r * S, fill=fill, outline=outline, width=max(1, int(width * S)),
    )


def line(d, p1, p2, fill=LINE, width=1.4, dash=None):
    if dash is None:
        d.line([p1[0] * S, p1[1] * S, p2[0] * S, p2[1] * S], fill=fill, width=max(1, int(width * S)))
        return
    total = math.hypot(p2[0] - p1[0], p2[1] - p1[1])
    if total == 0:
        return
    ux, uy = (p2[0] - p1[0]) / total, (p2[1] - p1[1]) / total
    pos = 0
    while pos < total:
        end = min(pos + dash[0], total)
        d.line(
            [(p1[0] + ux * pos) * S, (p1[1] + uy * pos) * S,
             (p1[0] + ux * end) * S, (p1[1] + uy * end) * S],
            fill=fill, width=max(1, int(width * S)),
        )
        pos += dash[0] + dash[1]


def arrow(d, p1, p2, fill=LINE, width=1.4, head=7, label=None, dash=None,
          label_off=(0, -12), label_size=11.5):
    line(d, p1, p2, fill=fill, width=width, dash=dash)
    ang = math.atan2(p2[1] - p1[1], p2[0] - p1[0])
    for sign in (0.42, -0.42):
        d.line(
            [p2[0] * S, p2[1] * S,
             (p2[0] - head * math.cos(ang - sign)) * S,
             (p2[1] - head * math.sin(ang - sign)) * S],
            fill=fill, width=max(1, int(width * S)),
        )
    if label:
        mx, my = (p1[0] + p2[0]) / 2 + label_off[0], (p1[1] + p2[1]) / 2 + label_off[1]
        tw = measure(d, label, label_size)
        th = 15 * len(label.split("\n")) + 5
        d.rounded_rectangle(
            [(mx - tw / 2 - 5) * S, (my - th / 2) * S,
             (mx + tw / 2 + 5) * S, (my + th / 2) * S],
            radius=4 * S, fill="#FFFFFF",
        )
        text(d, (mx, my), label, label_size, MUTED, anchor="mm")


def pill(d, cx, cy, s, fill=PILL, ink=PILL_INK, size=11):
    tw = measure(d, s, size)
    w, h = tw + 16, 20
    d.rounded_rectangle(
        [(cx - w / 2) * S, (cy - h / 2) * S, (cx + w / 2) * S, (cy + h / 2) * S],
        radius=10 * S, fill=fill,
    )
    text(d, (cx, cy), s, size, ink, anchor="mm")
    return w, h


def store(d, x, y, w, h, tag, name):
    rrect(d, (x, y, x + w, y + h), r=5, fill=STORE, outline="#86EFAC")
    line(d, (x + 34, y), (x + 34, y + h), fill="#86EFAC")
    center_text(d, (x, y, x + 34, y + h), tag, 11, HEAD)
    text(d, (x + 44, y + h / 2), name, 12, INK, anchor="lm")


def chen_entity(d, cx, cy, w, h, name):
    box = (cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2)
    d.rectangle(
        [box[0] * S, box[1] * S, box[2] * S, box[3] * S],
        fill=ENTITY_FILL, outline=ENTITY_BORDER, width=int(2.0 * S),
    )
    center_text(d, box, name, 14.5, "#064E3B")
    return box


def chen_diamond(d, cx, cy, w, h, name):
    pts = [
        (cx * S, (cy - h / 2) * S),
        ((cx + w / 2) * S, cy * S),
        (cx * S, (cy + h / 2) * S),
        ((cx - w / 2) * S, cy * S),
    ]
    d.polygon(pts, fill=DIAMOND_FILL, outline=DIAMOND_BORDER, width=int(1.7 * S))
    text(d, (cx, cy), name, 12, "#9A3412", anchor="mm")


def chen_attr(d, cx, cy, label, connect_to=None, pk=False, rx=46, ry=15):
    if connect_to is not None:
        line(d, (cx, cy), connect_to, fill="#94A3B8", width=1.15)
    tw = measure(d, label, 10.5)
    rx = max(rx, tw / 2 + 11)
    d.ellipse(
        [(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S],
        fill=ATTR_FILL, outline=ATTR_BORDER, width=int(1.3 * S),
    )
    text(d, (cx, cy), label, 10.5, INK, anchor="mm")
    if pk:
        d.line(
            [(cx - tw / 2) * S, (cy + 7) * S, (cx + tw / 2) * S, (cy + 7) * S],
            fill=INK, width=max(1, int(1.3 * S)),
        )


# ---------------------------------------------------------------- 图1 架构
def fig_architecture():
    w, h = 1220, 610
    img, d = canvas(w, h)

    text(d, (24, 22), "图 1  系统总体架构", 15, INK)
    text(d, (24, 44), "浏览器 Vue 3 单页工作台  →  Spring Boot REST API  →  MySQL 8.0 InnoDB（状态/事件双轨 + 触发器审计）", 12, MUTED)

    rrect(d, (36, 86, 1184, 188), r=10, fill="#F8FAFC", outline=BORDER)
    text(d, (52, 98), "表现层（Vue 3 + TypeScript + Element Plus）", 13, HEAD)
    ui_items = [
        ("发现广场", "悬停预览 / 分区 / 检索"),
        ("影院播放页", "播放 / 三连 / 评论 / 推荐"),
        ("数据洞察看板", "趋势图 / 窗口Top3 / 图谱"),
        ("创作工作台", "投稿 / 编辑 / 审计轨迹"),
        ("个人与全局追溯", "观看历史 / 全局行为审计"),
    ]
    for i, (t, sub) in enumerate(ui_items):
        x = 52 + i * 224
        rrect(d, (x, 124, x + 210, 174), r=8, fill="#FFFFFF", outline=BORDER)
        text(d, (x + 12, 132), t, 12.5, INK)
        text(d, (x + 12, 152), sub, 10.5, MUTED)

    rrect(d, (36, 218, 1184, 296), r=10, fill="#F0FDF4", outline=BORDER)
    text(d, (52, 230), "接口与鉴权层（Spring Security + JWT + Idempotency-Key）", 13, HEAD)
    api_items = [
        "/api/auth/* · /api/users/*",
        "/api/videos/* · /audit",
        "/api/videos/{id}/{play|like|share}",
        "/api/statistics/{overview|recommendations}",
        "/api/me/* · /api/admin/behaviors",
    ]
    for i, t in enumerate(api_items):
        x = 52 + i * 224
        rrect(d, (x, 254, x + 210, 282), r=6, fill="#FFFFFF", outline=BORDER)
        center_text(d, (x, 254, x + 210, 282), t, 10, INK)

    rrect(d, (36, 326, 1184, 450), r=10, fill="#F8FAFC", outline=BORDER)
    text(d, (52, 338), "业务逻辑层（Service，@Transactional 事务边界 + FOR SHARE 读写锁粒度控制）", 13, HEAD)
    svc_items = [
        ("AuthService", "注册 / 登录 / BCrypt"),
        ("VideoService", "上传 / 编辑 / 逻辑删除"),
        ("InteractionService", "播放 / 点赞 / 收藏 / 转发"),
        ("StatisticsController", "窗口函数 / 递归CTE推荐"),
        ("Follow & Comment", "双向关系 / 评论软删除"),
    ]
    for i, (t, sub) in enumerate(svc_items):
        x = 52 + i * 224
        rrect(d, (x, 364, x + 210, 434), r=8, fill="#FFFFFF", outline=BORDER)
        text(d, (x + 12, 374), t, 12, HEAD2)
        text(d, (x + 12, 396), sub, 10.5, MUTED)

    rrect(d, (36, 480, 620, 584), r=10, fill="#F0FDF4", outline=BORDER)
    text(d, (52, 492), "关系数据库层（MySQL 8.0 InnoDB）", 13, HEAD)
    db_items = [
        "12 张业务表 + 1 张审计表",
        "v_video_statistics 视图",
        "17 个二级索引（含降序联合索引）",
        "2 个 videos 状态保护与审计触发器",
    ]
    for i, t in enumerate(db_items):
        x = 52 + (i % 2) * 280
        y = 516 + (i // 2) * 30
        rrect(d, (x, y, x + 266, y + 24), r=6, fill="#FFFFFF", outline=BORDER)
        center_text(d, (x, y, x + 266, y + 24), t, 10.5, INK)

    rrect(d, (644, 480, 1184, 584), r=10, fill="#F8FAFC", outline=BORDER)
    text(d, (660, 492), "本地媒体文件存储", 13, HEAD)
    rrect(d, (660, 516, 1168, 550), r=6, fill="#FFFFFF", outline=BORDER)
    center_text(d, (660, 516, 1168, 550), "storage/videos/*.webm  →  /media/videos/**  静态资源映射", 11, INK)
    text(d, (660, 560), "数据库仅保存相对路径元数据，流媒体文件独立存储（18 部多分类实测视频）", 10.5, MUTED)

    arrow(d, (610, 188), (610, 215), fill=LINE)
    arrow(d, (610, 296), (610, 323), fill=LINE)
    arrow(d, (328, 450), (328, 477), fill=LINE)
    arrow(d, (914, 450), (914, 477), fill=LINE)

    save(img, w, h, "fig1-architecture.png")


# ---------------------------------------------------------------- 图2 顶层DFD
def fig_dfd0():
    w, h = 1000, 340
    img, d = canvas(w, h)
    text(d, (24, 22), "图 2  顶层数据流图（第 0 层）", 15, INK)
    text(d, (24, 44), "将整个系统视为单一处理节点，描述两类外部实体与系统之间的输入输出数据流", 12, MUTED)

    rrect(d, (40, 125, 190, 195), r=6, fill=FILL, outline=BORDER)
    center_text(d, (40, 125, 190, 195), "互联网用户", 14, INK)
    rrect(d, (810, 125, 960, 195), r=6, fill=FILL, outline=BORDER)
    center_text(d, (810, 125, 960, 195), "平台管理员", 14, INK)

    d.ellipse([395 * S, 105 * S, 605 * S, 225 * S], fill=ENTITY_FILL, outline=ENTITY_BORDER, width=int(1.8 * S))
    center_text(d, (395, 105, 605, 225), "P0\n短视频数据\n管理系统", 13.5, "#064E3B")

    arrow(d, (190, 144), (394, 144), label="注册登录、投稿、播放、点赞收藏转发评论", label_off=(0, -14), label_size=11)
    arrow(d, (394, 188), (190, 188), label="作品列表与详情、本人历史、统计与推荐", label_off=(0, 14), label_size=11)
    arrow(d, (810, 144), (606, 144), label="全局行为检索与审计查询条件", label_off=(0, -14), label_size=11)
    arrow(d, (606, 188), (810, 188), label="全平台行为明细、统计报表与触发器审计轨迹", label_off=(0, 14), label_size=11)

    save(img, w, h, "fig2-dfd0.png")


# ---------------------------------------------------------------- 图3 第一层DFD（补全双向输入输出数据流）
def fig_dfd1():
    w, h = 1180, 660
    img, d = canvas(w, h)
    text(d, (24, 22), "图 3  第一层数据流图（第 1 层）", 15, INK)
    text(d, (24, 44), "左侧为外部实体，中部为四个核心业务处理（含完整输入/输出返回流），右侧为六个数据存储", 12, MUTED)

    # 外部实体
    rrect(d, (30, 175, 176, 245), r=6, fill=FILL, outline=BORDER)
    center_text(d, (30, 175, 176, 245), "互联网用户", 13.5, INK)
    rrect(d, (30, 485, 176, 555), r=6, fill=FILL, outline=BORDER)
    center_text(d, (30, 485, 176, 555), "平台管理员", 13.5, INK)

    # 四个处理 P1..P4
    procs = [
        ("P1", "账号认证与资料维护", 110),
        ("P2", "作品发布、管理与浏览", 240),
        ("P3", "社交互动与评论处理", 370),
        ("P4", "行为追溯与统计推荐", 500),
    ]
    for tag, name, y in procs:
        rrect(d, (300, y, 536, y + 62), r=10, fill=ENTITY_FILL, outline=ENTITY_BORDER)
        text(d, (312, y + 9), tag, 10.5, HEAD)
        center_text(d, (300, y + 10, 536, y + 62), name, 13, "#064E3B")

    # 六个数据存储 D1..D6
    stores = [
        ("D1", "用户存储 users", 104),
        ("D2", "作品与分类 videos / video_categories", 184),
        ("D3", "关注双轨表 follow_relations / follow_events", 264),
        ("D4", "互动记录 play / video_likes / like_events / share", 344),
        ("D5", "评论存储 comments", 424),
        ("D6", "状态审计存储 video_audit（触发器自动写入）", 504),
    ]
    for tag, name, y in stores:
        store(d, 700, y, 446, 46, tag, name)

    # 外部实体 ↔ 处理（输入与返回输出齐全，错位排布防压线）
    arrow(d, (176, 184), (298, 130), label="注册/登录与资料修改", label_off=(-12, -13), label_size=10.5)
    arrow(d, (298, 152), (176, 200), label="JWT 令牌与个人资料", label_off=(8, 13), label_size=10.5)

    arrow(d, (176, 212), (298, 260), label="上传/编辑/删除请求", label_off=(-4, -12), label_size=10.5)
    arrow(d, (298, 284), (176, 226), label="作品列表与视频详情", label_off=(-10, 14), label_size=10.5)

    arrow(d, (150, 245), (298, 396), label="播放/点赞/收藏/转发/评论", label_off=(-24, 14), label_size=10.5)
    arrow(d, (298, 514), (126, 246), label="个人统计与二度推荐", label_off=(-38, 26), label_size=10.5)

    arrow(d, (176, 506), (298, 524), label="全局检索条件", label_off=(0, -12), label_size=10.5)
    arrow(d, (298, 546), (176, 538), label="明细报表与审计轨迹", label_off=(0, 14), label_size=10.5)

    # 处理 ↔ 数据存储
    arrow(d, (536, 134), (698, 127), label="读写 D1", label_off=(0, -12), label_size=10.5)
    arrow(d, (536, 262), (698, 207), label="读写 D2", label_off=(-12, -12), label_size=10.5)
    arrow(d, (536, 292), (698, 524), label="触发器写 D6", label_off=(44, 62), label_size=10)

    arrow(d, (536, 386), (698, 287), label="写 D3", label_off=(-34, -8), label_size=10)
    arrow(d, (536, 401), (698, 367), label="写 D4", label_off=(-30, -10), label_size=10)
    arrow(d, (536, 416), (698, 447), label="写 D5", label_off=(-28, 12), label_size=10)

    for sy in (222, 302, 382, 456, 536):
        line(d, (536, 534), (698, sy), fill="#94A3B8", width=1.15, dash=(6, 4))
    pill(d, 622, 558, "只读聚合 D2—D6", size=10.5)

    text(
        d, (30, 618),
        "说明：实线箭头表示业务请求或写入流，虚线表示统计与追溯的只读查询；P2 删除作品时由数据库触发器自动向 D6 写入状态迁移审计。",
        11, MUTED,
    )
    save(img, w, h, "fig3-dfd1.png")


# ---------------------------------------------------------------- 图4 标准 Chen 氏概念 E-R 图
def fig_er():
    w, h = 1380, 860
    img, d = canvas(w, h)
    text(d, (26, 22), "图 4  概念结构 E-R 图（Chen 氏表示法）", 15, INK)
    text(
        d, (26, 44),
        "矩形表示实体型，菱形表示联系，椭圆表示属性（主码加下划线）；概念层独立于具体物理字段类型与外键实现",
        12, MUTED,
    )

    # 实体中心坐标
    u_cx, u_cy = 258, 395     # 用户
    v_cx, v_cy = 845, 395     # 短视频
    c_cx, c_cy = 1210, 395    # 视频分类
    m_cx, m_cy = 550, 710     # 评论
    a_cx, a_cy = 1100, 710    # 状态审计记录

    # 1. 用户自反联系：关注 (M:N)
    f_cx, f_cy = 258, 152
    line(d, (u_cx - 34, u_cy - 28), (f_cx - 38, f_cy + 14), fill=LINE, width=1.4)
    line(d, (u_cx + 34, u_cy - 28), (f_cx + 38, f_cy + 14), fill=LINE, width=1.4)
    text(d, (u_cx - 44, u_cy - 68), "M（粉丝）", 10.5, HEAD2, anchor="rm")
    text(d, (u_cx + 44, u_cy - 68), "N（博主）", 10.5, HEAD2, anchor="lm")
    chen_attr(d, f_cx, 92, "关注状态/时间", connect_to=(f_cx, f_cy - 21), rx=58)
    chen_diamond(d, f_cx, f_cy, 94, 44, "关注")

    # 2. 用户 — 短视频 五条核心联系（92px 大间距，联系属性垂直居中悬挂，零交叉）
    uv_rels = [
        ("发布", "1", "N", 205, -20, None),
        ("点赞", "M", "N", 295, -10, "点赞状态/时间"),
        ("收藏", "M", "N", 385,   0, "收藏状态/时间"),
        ("播放", "M", "N", 475,  10, "开始时间/幂等键"),
        ("转发", "M", "N", 565,  20, "转发时间/幂等键"),
    ]
    d_cx = 550
    for rname, c_left, c_right, ry, anchor_dy, alabel in uv_rels:
        line(d, (u_cx + 66, u_cy + anchor_dy), (d_cx - 48, ry), fill=LINE, width=1.35)
        line(d, (d_cx + 48, ry), (v_cx - 70, v_cy + anchor_dy), fill=LINE, width=1.35)
        text(d, (d_cx - 64, ry - 11), c_left, 11, HEAD2, anchor="mm")
        text(d, (d_cx + 64, ry - 11), c_right, 11, HEAD2, anchor="mm")
        if alabel:
            chen_attr(d, d_cx, ry + 39, alabel, connect_to=(d_cx, ry + 20), rx=56, ry=13)
        chen_diamond(d, d_cx, ry, 94, 40, rname)

    # 3. 短视频 — 视频分类：属于 (N:1)
    cat_dx, cat_dy = 1030, 395
    line(d, (v_cx + 70, v_cy), (cat_dx - 46, cat_dy), fill=LINE, width=1.4)
    line(d, (cat_dx + 46, cat_dy), (c_cx - 68, c_cy), fill=LINE, width=1.4)
    text(d, (v_cx + 88, v_cy - 12), "N", 11, HEAD2, anchor="mm")
    text(d, (c_cx - 84, c_cy - 12), "1", 11, HEAD2, anchor="mm")
    chen_diamond(d, cat_dx, cat_dy, 92, 44, "属于")

    # 4. 用户 — 评论 (发表 1:N) 与 短视频 — 评论 (拥有 1:N)
    um_dx, um_dy = 370, 655
    line(d, (u_cx + 18, u_cy + 28), (um_dx - 24, um_dy - 15), fill=LINE, width=1.4)
    line(d, (um_dx + 36, um_dy + 10), (m_cx - 64, m_cy), fill=LINE, width=1.4)
    text(d, (u_cx + 36, u_cy + 48), "1", 11, HEAD2, anchor="mm")
    text(d, (m_cx - 80, m_cy - 12), "N", 11, HEAD2, anchor="mm")
    chen_diamond(d, um_dx, um_dy, 90, 42, "发表")

    vm_dx, vm_dy = 730, 655
    line(d, (v_cx - 18, v_cy + 28), (vm_dx + 24, vm_dy - 15), fill=LINE, width=1.4)
    line(d, (vm_dx - 36, vm_dy + 10), (m_cx + 64, m_cy), fill=LINE, width=1.4)
    text(d, (v_cx - 36, v_cy + 48), "1", 11, HEAD2, anchor="mm")
    text(d, (m_cx + 80, m_cy - 12), "N", 11, HEAD2, anchor="mm")
    chen_diamond(d, vm_dx, vm_dy, 90, 42, "拥有")

    # 5. 短视频 — 状态审计记录：状态审计 (1:N)
    va_dx, va_dy = 975, 565
    line(d, (v_cx + 36, v_cy + 28), (va_dx - 22, va_dy - 16), fill=LINE, width=1.4)
    line(d, (va_dx + 22, va_dy + 16), (a_cx - 40, a_cy - 26), fill=LINE, width=1.4)
    text(d, (v_cx + 58, v_cy + 44), "1", 11, HEAD2, anchor="mm")
    text(d, (a_cx - 60, a_cy - 36), "N", 11, HEAD2, anchor="mm")
    chen_diamond(d, va_dx, va_dy, 102, 44, "状态审计")

    # 6. 绘制各实体的椭圆属性
    u_attrs = [
        (78, 286, "用户编号", True),
        (68, 338, "登录账号", False),
        (64, 392, "密码哈希", False),
        (68, 446, "公开昵称", False),
        (80, 498, "个人简介", False),
        (124, 548, "角色/状态", False),
    ]
    for ax, ay, alabel, is_pk in u_attrs:
        chen_attr(d, ax, ay, alabel, connect_to=(u_cx - 56, u_cy), pk=is_pk, rx=48)

    v_attrs = [
        (745, 218, "视频编号", True),
        (845, 200, "作品标题", False),
        (948, 218, "作品简介", False),
        (968, 270, "文件相对路径", False),
        (738, 270, "发布状态", False),
        (845, 256, "发布/删除时间", False),
    ]
    for ax, ay, alabel, is_pk in v_attrs:
        chen_attr(d, ax, ay, alabel, connect_to=(v_cx, v_cy - 24), pk=is_pk, rx=52)

    c_attrs = [
        (1180, 286, "分类编号", True),
        (1288, 328, "分类名称", False),
        (1288, 462, "排序权重", False),
    ]
    for ax, ay, alabel, is_pk in c_attrs:
        chen_attr(d, ax, ay, alabel, connect_to=(c_cx, c_cy), pk=is_pk, rx=48)

    m_attrs = [
        (405, 782, "评论编号", True),
        (502, 796, "评论内容", False),
        (598, 796, "发表时间", False),
        (694, 782, "逻辑删除标志", False),
    ]
    for ax, ay, alabel, is_pk in m_attrs:
        chen_attr(d, ax, ay, alabel, connect_to=(m_cx, m_cy + 22), pk=is_pk, rx=48)

    a_attrs = [
        (986, 784, "审计编号", True),
        (1100, 796, "迁移前/后状态", False),
        (1218, 784, "变更时间", False),
    ]
    for ax, ay, alabel, is_pk in a_attrs:
        chen_attr(d, ax, ay, alabel, connect_to=(a_cx, a_cy + 22), pk=is_pk, rx=50)

    # 7. 最后绘制五个实体矩形框
    chen_entity(d, u_cx, u_cy, 132, 54, "用户")
    chen_entity(d, v_cx, v_cy, 140, 54, "短视频")
    chen_entity(d, c_cx, c_cy, 136, 54, "视频分类")
    chen_entity(d, m_cx, m_cy, 128, 52, "评论")
    chen_entity(d, a_cx, a_cy, 146, 52, "状态审计记录")

    text(
        d, (26, 824),
        "概念到逻辑映射说明：关注、点赞、收藏三组带状态演化的 M:N 联系在逻辑设计阶段拆分为「当前关系表 + 历史事件表」双轨关系模式，兼顾 O(1) 当前判定与完整操作回溯。",
        11, MUTED,
    )

    save(img, w, h, "fig4-er.png")


if __name__ == "__main__":
    fig_architecture()
    fig_dfd0()
    fig_dfd1()
    fig_er()
