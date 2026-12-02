<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import http, { dataOf } from '../../api/http'
import AppIcon from '../../components/AppIcon.vue'
import EmptyState from '../../components/EmptyState.vue'
import PageHeader from '../../components/PageHeader.vue'
import VideoCover from '../../components/VideoCover.vue'
import type { DataRow, PageResult } from '../../types'

const rows = ref<DataRow[]>([])
const categories = ref<DataRow[]>([])
const dialog = ref(false)
const form = reactive({ id: 0, title: '', description: '', categoryId: 0 })
const keyword = ref('')
const viewMode = ref<'list' | 'cards'>('list')
const saving = ref(false)
const deletingId = ref<number | null>(null)

const filteredRows = computed(() => {
  const key = keyword.value.trim().toLowerCase()
  if (!key) return rows.value
  return rows.value.filter(row => String(row.title || '').toLowerCase().includes(key))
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
  await ElMessageBox.confirm(`确认删除“${row.title}”？历史行为将保留。`, '逻辑删除')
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
      title="我的作品"
      subtitle="维护标题、简介和分类；删除采用逻辑删除，历史行为仍然保留。">
      <router-link to="/upload">
        <el-button type="primary"><AppIcon name="plus" :size="16" />发布作品</el-button>
      </router-link>
    </PageHeader>

    <div class="works-summary">
      <div><b>{{ rows.length }}</b><span>全部作品</span></div>
      <div><b>{{ publishedCount }}</b><span>已发布</span></div>
      <div><b>{{ deletedCount }}</b><span>已删除</span></div>
      <div><b>{{ totalPlays }}</b><span>累计播放</span></div>
    </div>

    <div class="works-toolbar">
      <div class="works-search">
        <AppIcon name="search" :size="16" />
        <input v-model="keyword" placeholder="搜索我的作品标题" />
      </div>
      <div class="view-toggle" aria-label="切换显示方式">
        <button :class="{ active: viewMode === 'list' }" @click="viewMode = 'list'">列表</button>
        <button :class="{ active: viewMode === 'cards' }" @click="viewMode = 'cards'">卡片</button>
      </div>
    </div>

    <div v-if="viewMode === 'list'" class="panel table-panel">
      <el-table :data="filteredRows">
        <el-table-column label="作品" min-width="260">
          <template #default="scope">
            <div class="work-title-cell">
              <div class="work-mini-cover">
                <VideoCover :file-path="scope.row.status === 'PUBLISHED' ? (scope.row.filePath ?? scope.row.file_path) : undefined" />
              </div>
              <div>
                <router-link :to="`/videos/${scope.row.id}`">{{ scope.row.title }}</router-link>
                <span>ID {{ scope.row.id }}</span>
              </div>
            </div>
          </template>
        </el-table-column>
        <el-table-column label="状态" width="110">
          <template #default="scope">
            <span class="status-pill" :class="scope.row.status === 'PUBLISHED' ? 'published' : 'deleted'">
              {{ scope.row.status === 'PUBLISHED' ? '已发布' : '已删除' }}
            </span>
          </template>
        </el-table-column>
        <el-table-column label="发布时间" width="165">
          <template #default="scope">{{ fmt(scope.row.publishedAt || scope.row.published_at) }}</template>
        </el-table-column>
        <el-table-column label="播放" width="90" align="right">
          <template #default="scope">{{ scope.row.playCount ?? scope.row.play_count ?? 0 }}</template>
        </el-table-column>
        <el-table-column label="操作" width="170" align="right">
          <template #default="scope">
            <el-button size="small" :disabled="scope.row.status !== 'PUBLISHED'" @click="edit(scope.row)">编辑</el-button>
            <el-button
              size="small"
              type="danger"
              :disabled="scope.row.status !== 'PUBLISHED'"
              :loading="deletingId === scope.row.id"
              @click="remove(scope.row)">
              删除
            </el-button>
          </template>
        </el-table-column>
      </el-table>
      <EmptyState v-if="!filteredRows.length" icon="video" title="没有匹配的作品" />
    </div>

    <div v-else-if="filteredRows.length" class="works-grid">
      <article v-for="row in filteredRows" :key="row.id" class="work-card">
        <router-link class="work-cover" :to="`/videos/${row.id}`">
          <VideoCover :file-path="row.status === 'PUBLISHED' ? (row.filePath ?? row.file_path) : undefined" />
          <span class="status-pill" :class="row.status === 'PUBLISHED' ? 'published' : 'deleted'">
            {{ row.status === 'PUBLISHED' ? '已发布' : '已删除' }}
          </span>
        </router-link>
        <div class="work-card-body">
          <h3>{{ row.title }}</h3>
          <p>{{ fmt(row.publishedAt || row.published_at) }}</p>
          <div class="work-actions">
            <el-button size="small" :disabled="row.status !== 'PUBLISHED'" @click="edit(row)">编辑</el-button>
            <el-button
              size="small"
              type="danger"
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

    <el-dialog v-model="dialog" title="修改作品" width="520px">
      <el-form label-position="top">
        <el-form-item label="标题">
          <el-input v-model="form.title" maxlength="120" show-word-limit />
        </el-form-item>
        <el-form-item label="简介">
          <el-input v-model="form.description" type="textarea" :rows="5" maxlength="1000" show-word-limit />
        </el-form-item>
        <el-form-item label="分类">
          <el-select v-model="form.categoryId" style="width:100%">
            <el-option v-for="category in categories" :key="category.id" :label="category.name" :value="category.id" />
          </el-select>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialog = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="save">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<style scoped>
.works-summary {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 10px;
  margin-bottom: 18px;
}
.works-summary div {
  padding: 17px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
  text-align: center;
}
.works-summary b {
  display: block;
  color: var(--text);
  font-size: 22px;
  font-weight: 650;
  font-variant-numeric: tabular-nums;
}
.works-summary span { display: block; margin-top: 5px; color: var(--muted); font-size: 12px; }
.works-toolbar {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 14px;
  margin-bottom: 18px;
}
.works-search {
  display: flex;
  width: min(420px, 100%);
  min-height: 40px;
  align-items: center;
  gap: 8px;
  padding: 0 12px;
  border: 1px solid var(--line);
  border-radius: var(--radius-control);
  background: var(--surface);
  color: var(--muted);
}
.works-search input { width: 100%; border: 0; outline: 0; background: transparent; color: var(--text); }
.view-toggle {
  display: flex;
  flex: none;
  padding: 4px;
  border: 1px solid var(--line);
  border-radius: var(--radius-control);
  background: var(--surface-subtle);
}
.view-toggle button {
  padding: 6px 13px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: var(--muted);
  cursor: pointer;
  font-size: 13px;
  font-weight: 500;
}
.view-toggle button.active { background: var(--surface); color: var(--brand); box-shadow: 0 1px 2px rgb(24 24 27 / 6%); }
.table-panel { padding: 8px 14px 14px; }
.work-title-cell {
  display: flex;
  align-items: center;
  gap: 12px;
  min-width: 0;
}
.work-mini-cover {
  width: 72px;
  overflow: hidden;
  flex: none;
  border-radius: 8px;
  aspect-ratio: 16 / 10;
}
.work-title-cell > div:last-child { display: grid; min-width: 0; gap: 3px; }
.work-title-cell a {
  overflow: hidden;
  color: var(--text);
  font-weight: 600;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.work-title-cell a:hover { color: var(--brand); }
.work-title-cell span { color: var(--muted-light); font-size: 12px; }
.status-pill {
  display: inline-flex;
  padding: 4px 9px;
  border-radius: 999px;
  font-size: 12px;
  font-weight: 600;
}
.status-pill.published { background: var(--success-soft); color: var(--success); }
.status-pill.deleted { background: var(--surface-subtle); color: var(--muted); }
.works-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(250px, 1fr));
  gap: 18px;
}
.work-card {
  overflow: hidden;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
}
.work-cover { position: relative; display: block; aspect-ratio: 16 / 10; }
.work-cover .status-pill { position: absolute; top: 10px; left: 10px; }
.work-card-body { padding: 14px; }
.work-card-body h3 {
  overflow: hidden;
  margin: 0;
  color: var(--text);
  font-size: 15px;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.work-card-body p { margin: 6px 0 14px; color: var(--muted); font-size: 12px; }
.work-actions { display: flex; gap: 8px; }
@media (max-width: 760px) {
  .works-summary { grid-template-columns: repeat(2, 1fr); }
  .works-toolbar { align-items: stretch; flex-direction: column; }
  .works-search { width: 100%; }
}
</style>
