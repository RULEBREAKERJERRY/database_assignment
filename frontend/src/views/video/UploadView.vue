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
    ElMessage.warning('请选择视频文件')
    return
  }
  if (objectUrl) URL.revokeObjectURL(objectUrl)
  file.value = selected
  objectUrl = URL.createObjectURL(selected)
  progress.value = 0
}

function onDrop(event: DragEvent) {
  dragging.value = false
  chooseFile(event.dataTransfer?.files?.[0])
}

async function submit() {
  if (!canSubmit.value) return ElMessage.warning('请填写标题、分类并选择视频')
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
})

onBeforeUnmount(() => {
  if (objectUrl) URL.revokeObjectURL(objectUrl)
})
</script>

<template>
  <div class="page upload-page">
    <PageHeader
      title="发布新作品"
      subtitle="上传视频、补充作品信息，成功后作品将直接公开发布。" />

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
          <strong>拖拽视频到这里，或点击选择</strong>
          <small>支持常见 MP4、WebM、MOV 格式，单文件不超过 200 MB</small>
        </label>

        <div v-else class="preview-card">
          <video :src="previewUrl" controls />
          <div class="file-meta">
            <AppIcon name="video" :size="18" />
            <span>{{ fileMeta }}</span>
            <button type="button" @click="file = undefined">重新选择</button>
          </div>
        </div>

        <div class="publish-checklist">
          <h3>发布前检查</h3>
          <p :class="{ done: Boolean(file) }">已选择可播放的视频文件</p>
          <p :class="{ done: Boolean(form.title.trim()) }">标题能够清楚表达作品内容</p>
          <p :class="{ done: Boolean(form.categoryId) }">已选择正确分类，便于首页筛选</p>
        </div>
      </section>

      <section class="form-panel panel">
        <el-form label-position="top" @submit.prevent="submit">
          <el-form-item label="视频标题" required>
            <el-input v-model="form.title" maxlength="120" show-word-limit placeholder="给作品起一个清晰的标题" />
          </el-form-item>
          <el-form-item label="作品简介">
            <el-input
              v-model="form.description"
              type="textarea"
              :rows="6"
              maxlength="1000"
              show-word-limit
              placeholder="介绍作品内容、亮点或创作背景" />
          </el-form-item>
          <el-form-item label="分类" required>
            <el-select v-model="form.categoryId" placeholder="选择作品分类" style="width:100%">
              <el-option v-for="category in categories" :key="category.id" :label="category.name" :value="category.id" />
            </el-select>
          </el-form-item>

          <div v-if="busy" class="upload-progress">
            <el-progress :percentage="progress" :stroke-width="8" />
            <span>正在上传，请勿关闭页面</span>
          </div>

          <el-button class="submit-button" type="primary" native-type="submit" :loading="busy" :disabled="!canSubmit">
            {{ busy ? '正在发布' : '上传并发布' }}
          </el-button>
        </el-form>
      </section>
    </div>
  </div>
</template>

<style scoped>
.upload-page { max-width: calc(1100px + (2 * var(--page-gutter))); }
.upload-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 420px;
  gap: 22px;
  align-items: start;
}
.media-column { display: grid; gap: 16px; min-width: 0; }
.drop-zone {
  display: grid;
  min-height: 390px;
  place-content: center;
  justify-items: center;
  gap: 12px;
  padding: 32px;
  border: 1.5px dashed var(--line-strong);
  border-radius: 20px;
  background: var(--surface);
  color: var(--text);
  cursor: pointer;
  text-align: center;
  transition: border-color .16s ease, background-color .16s ease;
}
.drop-zone:hover,
.drop-zone.dragging {
  border-color: var(--brand);
  background: var(--brand-soft);
}
.drop-zone input { position: absolute; width: 1px; height: 1px; opacity: 0; }
.drop-icon {
  display: grid;
  width: 66px;
  height: 66px;
  place-items: center;
  border-radius: 22px;
  background: var(--brand-soft);
  color: var(--brand);
}
.drop-zone strong { font-size: 18px; font-weight: 650; }
.drop-zone small { max-width: 360px; color: var(--muted); font-size: 13px; line-height: 1.7; }
.preview-card {
  overflow: hidden;
  border: 1px solid var(--line);
  border-radius: 20px;
  background: var(--surface);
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
  padding: 13px 15px;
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
  flex: none;
  border: 0;
  background: transparent;
  color: var(--brand);
  cursor: pointer;
  font-weight: 500;
}
.publish-checklist {
  padding: 18px 20px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
}
.publish-checklist h3 { margin: 0 0 10px; font-size: 15px; }
.publish-checklist p {
  position: relative;
  margin: 8px 0;
  padding-left: 20px;
  color: var(--muted);
  font-size: 13px;
}
.publish-checklist p::before {
  position: absolute;
  left: 0;
  color: var(--muted-light);
  content: "○";
}
.publish-checklist p.done { color: var(--text-secondary); }
.publish-checklist p.done::before { color: var(--success); content: "●"; }
.form-panel { padding: 26px; }
.submit-button { width: 100%; margin-top: 8px; }
.upload-progress {
  display: grid;
  gap: 7px;
  margin: 18px 0 4px;
  color: var(--muted);
  font-size: 12px;
}
@media (max-width: 860px) {
  .upload-layout { grid-template-columns: 1fr; }
  .drop-zone { min-height: 280px; }
}
</style>
