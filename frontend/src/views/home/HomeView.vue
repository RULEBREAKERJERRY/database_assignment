<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import http, { dataOf } from '../../api/http'
import AppIcon from '../../components/AppIcon.vue'
import EmptyState from '../../components/EmptyState.vue'
import PageHeader from '../../components/PageHeader.vue'
import VideoCard from '../../components/VideoCard.vue'
import type { DataRow, PageResult } from '../../types'

const route = useRoute()
const router = useRouter()

const videos = ref<DataRow[]>([])
const categories = ref<DataRow[]>([])
const authorOptions = ref<DataRow[]>([])
const total = ref(0)
const loading = ref(false)
const authorLoading = ref(false)

const filters = reactive({
  keyword: '',
  categoryId: undefined as number | undefined,
  authorId: undefined as number | undefined,
  page: 1,
  size: 12
})

async function load() {
  loading.value = true
  try {
    const params = {
      keyword: filters.keyword || undefined,
      categoryId: filters.categoryId,
      authorId: filters.authorId,
      page: filters.page,
      size: filters.size
    }
    const result = dataOf<PageResult<DataRow>>(await http.get('/videos', { params }))
    videos.value = result.items
    total.value = result.total
  } finally {
    loading.value = false
  }
}

/** 作者下拉是远程检索：默认给 20 个按粉丝数排序的用户，输入时按昵称/用户名模糊匹配。 */
async function searchAuthors(keyword = '') {
  authorLoading.value = true
  try {
    authorOptions.value = dataOf<DataRow[]>(
      await http.get('/users', { params: { keyword: keyword || undefined, limit: 20 } })
    )
  } finally {
    authorLoading.value = false
  }
}

function search() {
  filters.page = 1
  load()
}

function selectCategory(id?: number) {
  filters.categoryId = filters.categoryId === id ? undefined : id
  search()
}

function onAuthorChange(id?: number) {
  const query = { ...route.query }
  if (id) query.authorId = String(id)
  else delete query.authorId
  router.replace({ query })
  search()
}

onMounted(async () => {
  categories.value = dataOf<DataRow[]>(await http.get('/categories'))
  await searchAuthors()

  const fromQuery = Number(route.query.authorId)
  if (fromQuery) {
    filters.authorId = fromQuery
    if (!authorOptions.value.some(u => u.id === fromQuery)) {
      // 从个人主页跳过来时作者可能不在前 20 名里，单独取一次保证下拉能显示昵称。
      try {
        const user = dataOf<DataRow>(await http.get(`/users/${fromQuery}`))
        authorOptions.value = [{ id: user.id, nickname: user.nickname, username: user.username }, ...authorOptions.value]
      } catch {
        filters.authorId = undefined
      }
    }
  }
  await load()
})
</script>

<template>
  <div class="page discovery-page">
    <PageHeader title="发现好作品">
      <el-button type="primary" @click="search">刷新</el-button>
    </PageHeader>

    <div class="search-panel">
      <div class="search-box">
        <AppIcon name="search" :size="17" />
        <input
          v-model="filters.keyword"
          aria-label="搜索视频标题"
          placeholder="搜索视频标题"
          @keyup.enter="search" />
        <button v-if="filters.keyword" aria-label="清空搜索" @click="filters.keyword=''; search()">×</button>
      </div>
      <el-select
        v-model="filters.authorId"
        aria-label="作者"
        class="author-filter"
        placeholder="全部作者"
        clearable
        filterable
        remote
        :remote-method="searchAuthors"
        :loading="authorLoading"
        @change="onAuthorChange">
        <el-option
          v-for="item in authorOptions"
          :key="item.id"
          :label="`${item.nickname} (@${item.username})`"
          :value="item.id" />
      </el-select>
    </div>

    <div class="category-strip" aria-label="作品分类">
      <button :class="{ active: !filters.categoryId }" @click="selectCategory()">全部</button>
      <button
        v-for="category in categories"
        :key="category.id"
        :class="{ active: filters.categoryId === category.id }"
        @click="selectCategory(category.id)">
        {{ category.name }}
      </button>
    </div>

    <section v-loading="loading" class="results" aria-label="作品列表">
      <div v-if="videos.length" class="video-grid">
        <VideoCard v-for="video in videos" :key="video.id" :video="video" />
      </div>
      <EmptyState
        v-else-if="!loading"
        title="没有找到符合条件的作品"
        description="尝试更换关键词、分类或作者筛选条件。" />
    </section>

    <el-pagination
      v-if="total > filters.size"
      background
      layout="prev, pager, next"
      :total="total"
      :page-size="filters.size"
      v-model:current-page="filters.page"
      @current-change="load" />
  </div>
</template>

<style scoped>
.discovery-page { padding-top: 34px; }
.search-panel {
  display: grid;
  grid-template-columns: minmax(220px, 1fr) 270px;
  gap: 12px;
  margin-bottom: 16px;
}
.search-box {
  display: flex;
  min-height: 42px;
  align-items: center;
  gap: 9px;
  padding: 0 12px;
  border: 1px solid var(--line);
  border-radius: var(--radius-control);
  background: var(--surface);
  color: var(--muted);
}
.search-box:focus-within { border-color: var(--brand); }
.search-box input {
  width: 100%;
  min-width: 0;
  border: 0;
  outline: 0;
  background: transparent;
  color: var(--text);
  font-size: 14px;
}
.search-box input::placeholder { color: var(--muted-light); }
.search-box button {
  display: grid;
  width: 22px;
  height: 22px;
  flex: none;
  place-items: center;
  border: 0;
  border-radius: 50%;
  background: var(--surface-subtle);
  color: var(--muted);
  cursor: pointer;
  font-size: 16px;
}
.author-filter { width: 100%; }
.category-strip {
  display: flex;
  gap: 8px;
  margin-bottom: 24px;
  padding-bottom: 2px;
  overflow-x: auto;
  scrollbar-width: none;
}
.category-strip::-webkit-scrollbar { display: none; }
.category-strip button {
  flex: none;
  padding: 7px 14px;
  border: 1px solid var(--line);
  border-radius: 999px;
  background: var(--surface);
  color: var(--text-secondary);
  cursor: pointer;
  font-size: 13px;
  font-weight: 500;
  transition: background-color .16s ease, border-color .16s ease, color .16s ease;
}
.category-strip button:hover { border-color: var(--brand); color: var(--brand); }
.category-strip button.active {
  border-color: var(--brand);
  background: var(--brand);
  color: #fff;
}
.results { min-height: 220px; }
.el-pagination { margin-top: 30px; }
@media (max-width: 720px) {
  .search-panel { grid-template-columns: 1fr; }
  .discovery-page { padding-top: 28px; }
}
</style>
