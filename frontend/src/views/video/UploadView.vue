<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import http, { dataOf } from '../../api/http'
import AppIcon from '../../components/AppIcon.vue'
import PageHeader from '../../components/PageHeader.vue'
import type { DataRow } from '../../types'

const categories = ref<DataRow[]>([])
const file = ref<File>()
const busy = ref(false)
const progress = ref(0)
const dragging = ref(false)
const form = reactive({ title: '', description: '', categoryId: undefined as number | undefined })
const router = useRouter()

let objectUrl = ''
const previewUrl = computed(() => objectUrl)
const fileMeta = computed(() => {
  if (!file.value) return ''
  const size = file.value.size / 1024 / 1024
  return `${file.value.name} · ${size >= 100 ? Math.round(size) : size.toFixed(1)} MB`
})
const canSubmit = computed(() => Boolean(file.value && form.title.trim() && form.categoryId))

function chooseFile(selected?: File) {
  if (!selected) return
  if (!selected.type.startsWith('video/') && !/\.(mp4|webm|mov|m4v)$/i.test(selected.name)) {
    ElMessage.warning('请选择合法的视频文件')
    return
  }
  if (objectUrl) URL.revokeObjectURL(objectUrl)
  file.value = selected
  if (!form.title.trim()) {
    form.title = selected.name.replace(/\.[^.]+$/, '').slice(0, 80)
  }
  objectUrl = URL.createObjectURL(selected)
  progress.value = 0
}

function onDrop(event: DragEvent) {
  dragging.value = false
  chooseFile(event.dataTransfer?.files?.[0])
}

async function submit() {
  if (!canSubmit.value) return ElMessage.warning('请填写标题、选择分类并添加视频文件')
  const body = new FormData()
  body.append('title', form.title)
  body.append('description', form.description)
  body.append('categoryId', String(form.categoryId))
  body.append('file', file.value!)
  busy.value = true
  progress.value = 0
  try {
    const id = dataOf<number>(await http.post('/videos', body, {
      onUploadProgress(event) {
        if (event.total) progress.value = Math.round((event.loaded / event.total) * 100)
      }
    }))
    ElMessage.success('视频发布成功')
    router.push(`/videos/${id}`)
  } finally {
    busy.value = false
  }
}

onMounted(async () => {
  categories.value = dataOf<DataRow[]>(await http.get('/categories'))
  if (categories.value.length && !form.categoryId) {
    form.categoryId = categories.value[0].id
  }
})

onBeforeUnmount(() => {
  if (objectUrl) URL.revokeObjectURL(objectUrl)
})
</script>

<template>
  <div class="page upload-page">
    <PageHeader
      title="投稿中心 · 发布新作品"
      badge="Upload Studio"
      subtitle="选择本地 MP4 / WebM 视频并补充元数据，提交后文件保存至本地媒体库、相对路径写入数据库。" />

    <div class="upload-layout">
      <section class="media-column">
        <label
          v-if="!file"
          class="drop-zone"
          :class="{ dragging }"
          @dragover.prevent="dragging = true"
          @dragleave.prevent="dragging = false"
          @drop.prevent="onDrop">
          <input type="file" accept="video/*" @change="chooseFile(($event.target as HTMLInputElement).files?.[0])" />
          <span class="drop-icon"><AppIcon name="upload" :size="30" /></span>
          <strong>拖拽视频文件到此处，或点击选择</strong>
          <small>支持 MP4、WebM、MOV 格式 · 单文件最大 200 MB · 可直接选用 storage/videos 下的分类素材</small>
          <span class="choose-pill">选择本地视频</span>
        </label>

        <div v-else class="preview-card">
          <video :src="previewUrl" controls playsinline />
          <div class="file-meta">
            <AppIcon name="video" :size="18" />
            <span>{{ fileMeta }}</span>
            <button type="button" @click="file = undefined">更换视频</button>
          </div>
        </div>

        <div class="panel checklist-panel">
          <h3>发布准备度检查</h3>
          <div class="check-grid">
            <div class="check-item" :class="{ done: Boolean(file) }">
              <span><AppIcon name="check" :size="14" /></span>
              <div>
                <strong>视频文件就绪</strong>
                <small>{{ file ? '已装载本地预览' : '等待选择视频文件' }}</small>
              </div>
            </div>
            <div class="check-item" :class="{ done: Boolean(form.title.trim()) }">
              <span><AppIcon name="check" :size="14" /></span>
              <div>
                <strong>作品标题非空</strong>
                <small>受数据库 ck_videos_title 约束</small>
              </div>
            </div>
            <div class="check-item" :class="{ done: Boolean(form.categoryId) }">
              <span><AppIcon name="check" :size="14" /></span>
              <div>
                <strong>所属频道分区</strong>
                <small>外键关联 video_categories</small>
              </div>
            </div>
          </div>
        </div>
      </section>

      <section class="panel form-panel">
        <el-form label-position="top" @submit.prevent="submit">
          <el-form-item label="作品标题" required>
            <el-input v-model="form.title" maxlength="120" show-word-limit placeholder="给作品起一个清晰吸睛的标题" />
          </el-form-item>

          <el-form-item label="选择频道分区" required>
            <div class="category-pills">
              <button
                v-for="cat in categories"
                :key="cat.id"
                type="button"
                :class="{ active: form.categoryId === cat.id }"
                @click="form.categoryId = cat.id">
                {{ cat.name }}
              </button>
            </div>
          </el-form-item>

          <el-form-item label="作品简介">
            <el-input
              v-model="form.description"
              type="textarea"
              :rows="5"
              maxlength="1000"
              show-word-limit
              placeholder="补充画面看点、拍摄地点或创作背景（选填）" />
          </el-form-item>

          <div v-if="busy" class="upload-progress">
            <el-progress :percentage="progress" :stroke-width="8" />
            <span>正在上传并写入数据库，请稍候…</span>
          </div>

          <el-button class="submit-button" type="primary" native-type="submit" :loading="busy" :disabled="!canSubmit">
            <AppIcon name="upload" :size="16" />
            {{ busy ? '正在发布…' : '立即投稿发布' }}
          </el-button>
        </el-form>
      </section>
    </div>
  </div>
</template>

<style scoped>
.upload-layout {
  display: grid;
  grid-template-columns: minmax(0, 1.15fr) 420px;
  gap: 20px;
  align-items: start;
}
.media-column { display: grid; gap: 16px; min-width: 0; }

.drop-zone {
  display: grid;
  min-height: 360px;
  place-content: center;
  justify-items: center;
  gap: 12px;
  padding: 36px;
  border: 2px dashed var(--line-strong);
  border-radius: var(--radius-panel);
  background: var(--surface);
  color: var(--text);
  cursor: pointer;
  text-align: center;
  transition: border-color 0.18s ease, background-color 0.18s ease, transform 0.18s ease;
}
.drop-zone:hover,
.drop-zone.dragging {
  border-color: var(--brand);
  background: var(--brand-soft);
}
.drop-zone input { position: absolute; width: 1px; height: 1px; opacity: 0; }
.drop-icon {
  display: grid;
  width: 64px;
  height: 64px;
  place-items: center;
  border-radius: 20px;
  background: var(--brand-soft);
  color: var(--brand-deep);
}
.drop-zone strong { font-size: 18px; font-weight: 700; }
.drop-zone small { max-width: 400px; color: var(--muted); font-size: 13px; line-height: 1.65; }
.choose-pill {
  margin-top: 6px;
  padding: 8px 18px;
  border-radius: 999px;
  background: var(--brand);
  color: #fff;
  font-size: 13px;
  font-weight: 650;
  box-shadow: 0 6px 14px rgb(251 86 120 / 26%);
}

.preview-card {
  overflow: hidden;
  border: 1px solid var(--line);
  border-radius: var(--radius-panel);
  background: var(--surface);
  box-shadow: var(--shadow-panel);
}
.preview-card video {
  display: block;
  width: 100%;
  aspect-ratio: 16 / 9;
  background: var(--player);
}
.file-meta {
  display: flex;
  align-items: center;
  gap: 9px;
  padding: 12px 16px;
  color: var(--text-secondary);
  font-size: 13px;
}
.file-meta span {
  min-width: 0;
  flex: 1;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.file-meta button {
  border: 0;
  background: transparent;
  color: var(--brand-deep);
  cursor: pointer;
  font-weight: 650;
}

.checklist-panel h3 { margin: 0 0 12px; font-size: 14.5px; font-weight: 700; }
.check-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 10px;
}
.check-item {
  display: flex;
  align-items: center;
  gap: 9px;
  padding: 10px 11px;
  border-radius: 11px;
  background: var(--surface-subtle);
}
.check-item > span {
  display: grid;
  width: 24px;
  height: 24px;
  flex: none;
  place-items: center;
  border-radius: 50%;
  background: #dce2ec;
  color: #fff;
}
.check-item.done > span {
  background: var(--success);
}
.check-item strong { display: block; font-size: 12.5px; font-weight: 650; }
.check-item small { display: block; margin-top: 2px; color: var(--muted); font-size: 11px; }

.category-pills {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}
.category-pills button {
  padding: 6px 14px;
  border: 1px solid var(--line);
  border-radius: 999px;
  background: var(--surface-subtle);
  color: var(--text-secondary);
  cursor: pointer;
  font-size: 13px;
  font-weight: 600;
  transition: all 0.15s ease;
}
.category-pills button:hover {
  border-color: var(--brand);
  color: var(--brand-deep);
}
.category-pills button.active {
  border-color: var(--brand);
  background: var(--brand);
  color: #fff;
}

.form-panel { padding: 24px; }
.submit-button {
  width: 100%;
  height: 42px;
  margin-top: 8px;
  gap: 6px;
}
.upload-progress {
  display: grid;
  gap: 7px;
  margin: 14px 0 6px;
  color: var(--muted);
  font-size: 12px;
}

@media (max-width: 920px) {
  .upload-layout { grid-template-columns: 1fr; }
  .check-grid { grid-template-columns: 1fr; }
}
</style>
