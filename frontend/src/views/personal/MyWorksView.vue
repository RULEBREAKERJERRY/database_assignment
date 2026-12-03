<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import http, { dataOf } from '../../api/http'
import AppIcon from '../../components/AppIcon.vue'
import AuditTrailDrawer from '../../components/AuditTrailDrawer.vue'
import EmptyState from '../../components/EmptyState.vue'
import PageHeader from '../../components/PageHeader.vue'
import VideoCover from '../../components/VideoCover.vue'
import type { DataRow, PageResult } from '../../types'

const rows = ref<DataRow[]>([])
const categories = ref<DataRow[]>([])
const dialog = ref(false)
const form = reactive({ id: 0, title: '', description: '', categoryId: 0 })
const keyword = ref('')
const statusFilter = ref<'ALL' | 'PUBLISHED' | 'DELETED'>('ALL')
const viewMode = ref<'list' | 'cards'>('list')
const saving = ref(false)
const deletingId = ref<number | null>(null)
const auditDrawer = ref(false)
const auditVideoId = ref<number | null>(null)

function openAudit(id: number) {
  auditVideoId.value = id
  auditDrawer.value = true
}

const filteredRows = computed(() => {
  const key = keyword.value.trim().toLowerCase()
  return rows.value.filter(row => {
    if (statusFilter.value !== 'ALL' && row.status !== statusFilter.value) return false
    if (!key) return true
    return String(row.title || '').toLowerCase().includes(key)
  })
})
const publishedCount = computed(() => rows.value.filter(row => row.status === 'PUBLISHED').length)
const deletedCount = computed(() => rows.value.filter(row => row.status === 'DELETED').length)
const totalPlays = computed(() => rows.value.reduce((sum, row) => sum + Number(row.playCount ?? row.play_count ?? 0), 0))
const fmt = (time?: string) => time ? String(time).replace('T', ' ').slice(0, 16) : '—'

async function load() {
  rows.value = dataOf<PageResult<DataRow>>(await http.get('/me/videos', { params: { size: 50 } })).items
}

function edit(row: DataRow) {
  Object.assign(form, {
    id: row.id,
    title: row.title,
    description: row.description,
    categoryId: row.categoryId || row.category_id
  })
  dialog.value = true
}

async function save() {
  saving.value = true
  try {
    await http.put(`/videos/${form.id}`, form)
    ElMessage.success('作品信息已更新')
    dialog.value = false
    await load()
  } finally {
    saving.value = false
  }
}

async function remove(row: DataRow) {
  const confirmed = await ElMessageBox.confirm(`确认删除“${row.title}”？删除后作品将停止公开，且无法恢复。已有互动记录会保留。`, '删除作品', {
    confirmButtonText: '确认删除',
    cancelButtonText: '取消',
    type: 'warning'
  }).then(() => true, () => false)
  if (!confirmed) return
  deletingId.value = row.id
  try {
    await http.delete(`/videos/${row.id}`)
    ElMessage.success('作品已删除')
    await load()
  } finally {
    deletingId.value = null
  }
}

onMounted(async () => {
  categories.value = dataOf<DataRow[]>(await http.get('/categories'))
  await load()
})
</script>

<template>
  <div class="page works-page">
    <PageHeader
      title="作品管理工作台"
      badge="Creator Studio"
      subtitle="编辑作品信息，或查看作品的状态记录。">
      <router-link to="/upload">
        <el-button type="primary"><AppIcon name="plus" :size="15" />发布新作品</el-button>
      </router-link>
    </PageHeader>

    <div class="kpi-strip">
      <div class="kpi-tile coral">
        <span class="tile-icon"><AppIcon name="video" :size="24" /></span>
        <div><b>{{ rows.length }}</b><span>全部作品</span></div>
      </div>
      <div class="kpi-tile emerald">
        <span class="tile-icon"><AppIcon name="check" :size="24" /></span>
        <div><b>{{ publishedCount }}</b><span>已发布</span></div>
      </div>
      <div class="kpi-tile amber">
        <span class="tile-icon"><AppIcon name="trash" :size="24" /></span>
        <div><b>{{ deletedCount }}</b><span>已删除</span></div>
      </div>
      <div class="kpi-tile blue">
        <span class="tile-icon"><AppIcon name="eye" :size="24" /></span>
        <div><b>{{ totalPlays }}</b><span>累计总播放</span></div>
      </div>
    </div>

    <div class="works-toolbar">
      <div class="toolbar-left">
        <div class="works-search">
          <AppIcon name="search" :size="16" />
          <input v-model="keyword" placeholder="搜索我的作品标题…" />
        </div>
        <div class="status-tabs">
          <button type="button" :class="{ active: statusFilter === 'ALL' }" @click="statusFilter = 'ALL'">全部</button>
          <button type="button" :class="{ active: statusFilter === 'PUBLISHED' }" @click="statusFilter = 'PUBLISHED'">已发布</button>
          <button type="button" :class="{ active: statusFilter === 'DELETED' }" @click="statusFilter = 'DELETED'">已删除</button>
        </div>
      </div>

      <div class="view-toggle" aria-label="切换显示方式">
        <button type="button" :class="{ active: viewMode === 'list' }" @click="viewMode = 'list'">
          <AppIcon name="list" :size="15" />列表
        </button>
        <button type="button" :class="{ active: viewMode === 'cards' }" @click="viewMode = 'cards'">
          <AppIcon name="grid" :size="15" />卡片
        </button>
      </div>
    </div>

    <div v-if="viewMode === 'list'" class="panel table-panel">
      <el-table :data="filteredRows">
        <el-table-column label="作品信息" min-width="290">
          <template #default="scope">
            <div class="work-title-cell">
              <div class="work-mini-cover">
                <VideoCover
                  :file-path="scope.row.status === 'PUBLISHED' ? (scope.row.filePath ?? scope.row.file_path) : undefined"
                  :cover-path="scope.row.status === 'PUBLISHED' ? (scope.row.coverPath ?? scope.row.cover_path) : undefined" />
              </div>
              <div class="work-meta">
                <router-link v-if="scope.row.status === 'PUBLISHED'" :to="`/videos/${scope.row.id}`" class="work-link">
                  {{ scope.row.title }}
                </router-link>
                <span v-else class="work-deleted-title">{{ scope.row.title }}</span>
                <small>编号 {{ scope.row.id }} · {{ scope.row.categoryName || scope.row.category_name || '未分类' }}</small>
              </div>
            </div>
          </template>
        </el-table-column>
        <el-table-column label="状态" width="115">
          <template #default="scope">
            <span class="status-pill" :class="scope.row.status === 'PUBLISHED' ? 'published' : 'deleted'">
              {{ scope.row.status === 'PUBLISHED' ? '已发布' : '已删除' }}
            </span>
          </template>
        </el-table-column>
        <el-table-column label="播放 / 获赞 / 评论" width="165">
          <template #default="scope">
            <div class="metric-inline">
              <span><AppIcon name="eye" :size="13" />{{ scope.row.playCount ?? scope.row.play_count ?? 0 }}</span>
              <span><AppIcon name="heart" :size="13" />{{ scope.row.currentLikeCount ?? scope.row.current_like_count ?? 0 }}</span>
              <span><AppIcon name="comment" :size="13" />{{ scope.row.validCommentCount ?? scope.row.valid_comment_count ?? 0 }}</span>
            </div>
          </template>
        </el-table-column>
        <el-table-column label="发布时间" width="165">
          <template #default="scope">{{ fmt(scope.row.publishedAt || scope.row.published_at) }}</template>
        </el-table-column>
        <el-table-column label="操作" width="225" align="right">
          <template #default="scope">
            <el-button size="small" @click="openAudit(scope.row.id)">状态记录</el-button>
            <el-button size="small" :disabled="scope.row.status !== 'PUBLISHED'" @click="edit(scope.row)">编辑</el-button>
            <el-button
              size="small"
              type="danger"
              plain
              :disabled="scope.row.status !== 'PUBLISHED'"
              :loading="deletingId === scope.row.id"
              @click="remove(scope.row)">
              删除
            </el-button>
          </template>
        </el-table-column>
      </el-table>
      <EmptyState v-if="!filteredRows.length" icon="video" title="没有匹配的作品" description="可以调整关键词或发布你的第一条作品。" />
    </div>

    <div v-else-if="filteredRows.length" class="works-grid">
      <article v-for="row in filteredRows" :key="row.id" class="work-card">
        <component
          :is="row.status === 'PUBLISHED' ? 'router-link' : 'div'"
          class="work-cover"
          :to="row.status === 'PUBLISHED' ? `/videos/${row.id}` : undefined">
          <VideoCover
            :file-path="row.status === 'PUBLISHED' ? (row.filePath ?? row.file_path) : undefined"
            :cover-path="row.status === 'PUBLISHED' ? (row.coverPath ?? row.cover_path) : undefined" />
          <span class="status-pill" :class="row.status === 'PUBLISHED' ? 'published' : 'deleted'">
            {{ row.status === 'PUBLISHED' ? '已发布' : '已删除' }}
          </span>
        </component>
        <div class="work-card-body">
          <h3>{{ row.title }}</h3>
          <p>{{ fmt(row.publishedAt || row.published_at) }} · 播放 {{ row.playCount ?? row.play_count ?? 0 }}</p>
          <div class="work-actions">
            <el-button size="small" @click="openAudit(row.id)">状态记录</el-button>
            <el-button size="small" :disabled="row.status !== 'PUBLISHED'" @click="edit(row)">编辑</el-button>
            <el-button
              size="small"
              type="danger"
              plain
              :disabled="row.status !== 'PUBLISHED'"
              :loading="deletingId === row.id"
              @click="remove(row)">
              删除
            </el-button>
          </div>
        </div>
      </article>
    </div>
    <EmptyState v-else icon="video" title="没有匹配的作品" />

    <el-dialog v-model="dialog" title="编辑作品信息" width="520px">
      <el-form label-position="top">
        <el-form-item label="标题">
          <el-input v-model="form.title" maxlength="120" show-word-limit />
        </el-form-item>
        <el-form-item label="简介">
          <el-input v-model="form.description" type="textarea" :rows="5" maxlength="1000" show-word-limit />
        </el-form-item>
        <el-form-item label="频道分类">
          <el-select v-model="form.categoryId" style="width:100%">
            <el-option v-for="category in categories" :key="category.id" :label="category.name" :value="category.id" />
          </el-select>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialog = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="save">保存修改</el-button>
      </template>
    </el-dialog>

    <AuditTrailDrawer v-model="auditDrawer" :video-id="auditVideoId" />
  </div>
</template>

<style scoped>
.kpi-strip {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 14px;
  margin-bottom: 18px;
}
.kpi-tile {
  display: flex;
  align-items: center;
  gap: 13px;
  padding: 17px 18px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
  box-shadow: var(--shadow-xs);
}
.tile-icon {
  display: grid;
  width: 40px;
  height: 40px;
  flex: none;
  place-items: center;
  border-radius: 12px;
}
.kpi-tile.coral .tile-icon { background: var(--brand-soft); color: var(--brand-deep); }
.kpi-tile.emerald .tile-icon { background: var(--success-soft); color: var(--success-text); }
.kpi-tile.amber .tile-icon { background: var(--warning-soft); color: var(--warning-text); }
.kpi-tile.blue .tile-icon { background: var(--accent-blue-soft); color: var(--accent-blue-text); }
.kpi-tile b {
  display: block;
  color: var(--text);
  font-size: 22px;
  font-weight: 750;
  line-height: 1.1;
  font-variant-numeric: tabular-nums;
}
.kpi-tile span:not(.tile-icon) {
  display: block;
  margin-top: 4px;
  color: var(--muted);
  font-size: 12px;
}

.works-toolbar {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin-bottom: 16px;
  padding: 10px 14px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
}
.toolbar-left {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 10px;
  flex: 1;
}
.works-search {
  display: flex;
  width: min(300px, 100%);
  height: 36px;
  align-items: center;
  gap: 8px;
  padding: 0 12px;
  border-radius: 9px;
  background: var(--surface-subtle);
  color: var(--muted);
}
.works-search input {
  width: 100%;
  border: 0;
  outline: 0;
  background: transparent;
  color: var(--text);
  font-size: 13px;
}

.status-tabs,
.view-toggle {
  display: inline-flex;
  padding: 3px;
  border-radius: 9px;
  background: var(--surface-subtle);
}
.status-tabs button,
.view-toggle button {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  padding: 5px 12px;
  border: 0;
  border-radius: 7px;
  background: transparent;
  color: var(--muted);
  cursor: pointer;
  font-size: 12.5px;
  font-weight: 600;
}
.status-tabs button.active,
.view-toggle button.active {
  background: var(--surface);
  color: var(--brand-deep);
  box-shadow: var(--shadow-xs);
}

.table-panel { padding: 8px 16px 18px; }
.work-title-cell {
  display: flex;
  align-items: center;
  gap: 12px;
}
.work-mini-cover {
  width: 92px;
  aspect-ratio: 16 / 9;
  flex: none;
  overflow: hidden;
  border-radius: 8px;
  background: var(--player);
}
.work-meta { min-width: 0; display: grid; gap: 3px; }
.work-link {
  color: var(--text);
  font-size: 14px;
  font-weight: 650;
}
.work-link:hover { color: var(--brand-deep); }
.work-deleted-title {
  color: var(--muted);
  font-size: 14px;
  text-decoration: line-through;
}
.work-meta small { color: var(--muted-light); font-size: 11.5px; }

.metric-inline {
  display: flex;
  align-items: center;
  gap: 12px;
  color: var(--muted);
  font-size: 12.5px;
  font-variant-numeric: tabular-nums;
}
.metric-inline span {
  display: inline-flex;
  align-items: center;
  gap: 4px;
}

.status-pill {
  display: inline-flex;
  padding: 3px 10px;
  border-radius: 999px;
  font-size: 12px;
  font-weight: 650;
}
.status-pill.published { background: var(--success-soft); color: var(--success-text); }
.status-pill.deleted { background: var(--surface-subtle); color: var(--muted); }

.works-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
  gap: 18px;
}
.work-card {
  overflow: hidden;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
  box-shadow: var(--shadow-xs);
}
.work-cover {
  position: relative;
  display: block;
  aspect-ratio: 16 / 9;
  background: var(--player);
}
.work-cover .status-pill {
  position: absolute;
  top: 10px;
  right: 10px;
  z-index: 2;
}
.work-card-body { padding: 14px 16px; }
.work-card-body h3 { margin: 0; font-size: 15px; font-weight: 650; }
.work-card-body p { margin: 6px 0 12px; color: var(--muted); font-size: 12px; }
.work-actions { display: flex; gap: 8px; }

@media (max-width: 900px) {
  .kpi-strip { grid-template-columns: repeat(2, 1fr); }
}
@media (max-width: 560px) {
  .kpi-strip { grid-template-columns: 1fr; }
}
</style>
