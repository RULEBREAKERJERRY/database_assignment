<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import http, { dataOf } from '../../api/http'
import VideoCover from '../../components/VideoCover.vue'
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

const value = (row: DataRow, camel: string, snake: string) => row[camel] ?? row[snake] ?? 0
const featured = computed(() => filters.page === 1 ? videos.value[0] : undefined)
const otherVideos = computed(() => featured.value ? videos.value.slice(1) : videos.value)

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

function onAuthorChange(id?: number) {
  filters.page = 1
  // 把作者条件写进地址栏，刷新或分享链接时筛选状态不丢。
  const query = { ...route.query }
  if (id) query.authorId = String(id)
  else delete query.authorId
  router.replace({ query })
  load()
}

function search() {
  filters.page = 1
  load()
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
    <div class="discovery-heading">
      <h1>发现作品</h1>
      <span class="result-count" aria-live="polite">{{ total }} 个作品</span>
    </div>

    <form class="discovery-filters" aria-label="筛选作品" @submit.prevent="search">
      <el-input
        v-model="filters.keyword"
        aria-label="搜索视频标题"
        placeholder="搜索视频标题"
        clearable
        @clear="search" />
      <el-select
        v-model="filters.categoryId" aria-label="分类" placeholder="全部分类" clearable
        @change="search">
        <el-option v-for="item in categories" :key="item.id" :label="item.name" :value="item.id" />
      </el-select>
      <el-select
        v-model="filters.authorId" aria-label="作者" placeholder="全部作者" clearable filterable remote
        :remote-method="searchAuthors" :loading="authorLoading"
        @change="onAuthorChange">
        <el-option
          v-for="item in authorOptions" :key="item.id"
          :label="`${item.nickname} (@${item.username})`" :value="item.id" />
      </el-select>
      <el-button native-type="submit" type="primary">查询</el-button>
    </form>

    <section v-loading="loading" class="discovery-results" aria-label="作品列表">
      <router-link
        v-if="featured"
        :to="`/videos/${featured.id}`"
        :aria-label="`观看：${featured.title}`"
        class="featured-video">
        <div class="featured-copy">
          <div class="featured-meta">
            <span class="featured-category">{{ value(featured, 'categoryName', 'category_name') }}</span>
            <span>{{ value(featured, 'authorName', 'author_name') }}</span>
          </div>
          <h2>{{ featured.title }}</h2>
          <p v-if="featured.description" class="featured-description">{{ featured.description }}</p>
          <span class="watch-action"><span aria-hidden="true">▶</span> 观看视频</span>
          <div class="featured-stats">
            <span><b>{{ value(featured, 'playCount', 'play_count') }}</b> 播放</span>
            <span><b>{{ value(featured, 'currentLikeCount', 'current_like_count') }}</b> 点赞</span>
            <span><b>{{ value(featured, 'validCommentCount', 'valid_comment_count') }}</b> 评论</span>
          </div>
        </div>
        <VideoCover class="featured-cover" :file-path="featured.filePath ?? featured.file_path" priority />
      </router-link>

      <div v-if="otherVideos.length" class="video-grid">
        <router-link v-for="video in otherVideos" :key="video.id" :to="`/videos/${video.id}`" class="video-card">
          <div class="video-thumb">
            <VideoCover :file-path="video.filePath ?? video.file_path" />
          </div>
          <div class="video-card-body">
            <h3>{{ video.title }}</h3>
            <div class="muted">{{ value(video, 'authorName', 'author_name') }} · {{ value(video, 'categoryName', 'category_name') }}</div>
            <div class="stat-row">
              <span>{{ value(video, 'playCount', 'play_count') }} 播放</span>
              <span>{{ value(video, 'currentLikeCount', 'current_like_count') }} 点赞</span>
              <span>{{ value(video, 'validCommentCount', 'valid_comment_count') }} 评论</span>
            </div>
          </div>
        </router-link>
      </div>
      <div v-if="!loading && !videos.length" class="empty panel">没有找到符合条件的作品</div>
    </section>

    <el-pagination
      v-if="total > filters.size"
      style="justify-content:center;margin-top:30px" background
      layout="prev, pager, next"
      :total="total" :page-size="filters.size"
      v-model:current-page="filters.page" @current-change="load" />
  </div>
</template>

<style scoped>
.discovery-page { padding-top: clamp(28px, 5vw, 62px); padding-bottom: 44px; }
.discovery-heading { display: flex; align-items: end; justify-content: space-between; gap: 12px; margin-bottom: 20px; }
.discovery-heading h1 { margin: 0; font-size: clamp(32px, 5.1vw, 59px); line-height: 1.15; letter-spacing: -.05em; }
.result-count { padding-bottom: 5px; color: var(--muted); font-size: 14px; font-variant-numeric: tabular-nums; white-space: nowrap; }
.discovery-filters {
  display: grid;
  grid-template-columns: minmax(160px, 1.7fr) minmax(105px, .8fr) minmax(110px, 1fr) auto;
  align-items: center;
  gap: 10px;
  margin-bottom: 20px;
  padding: 12px;
  border: 1px solid var(--line);
  border-radius: 12px;
  background: var(--surface);
  --el-input-height: 42px;
}
.discovery-filters :deep(.el-input__wrapper),
.discovery-filters :deep(.el-select__wrapper) { min-height: 42px; background: #f9faf5; }
.discovery-filters .el-button { height: 42px; padding-inline: 23px; }
.discovery-results { min-height: 70px; }
.featured-video {
  position: relative;
  isolation: isolate;
  display: grid;
  grid-template-columns: minmax(0, 2fr) minmax(0, 3fr);
  min-height: clamp(360px, 38vw, 480px);
  overflow: hidden;
  border-radius: 20px;
  background: #132a22;
  box-shadow: 0 18px 34px #162a2119;
  color: #f7f7e9;
}
.featured-copy {
  position: relative;
  z-index: 1;
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  padding: clamp(26px, 4vw, 54px);
  background: linear-gradient(130deg, #132a22, #1d382c);
}
.featured-meta, .featured-stats { display: flex; align-items: center; flex-wrap: wrap; gap: 7px 13px; font-size: 13px; }
.featured-meta { color: #d4dfc7; overflow-wrap: anywhere; }
.featured-category { border: 1px solid #c3db975e; border-radius: 999px; padding: 4px 9px; color: #e5efc3; }
.featured-copy h2 {
  display: -webkit-box;
  -webkit-line-clamp: 3;
  -webkit-box-orient: vertical;
  overflow: hidden;
  margin: 22px 0 0;
  font-size: clamp(28px, 3.9vw, 56px);
  line-height: 1.13;
  letter-spacing: -.055em;
  text-wrap: balance;
  overflow-wrap: anywhere;
}
.featured-description {
  display: -webkit-box;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
  margin: 12px 0 0;
  color: #d4dfc7;
  font-size: 14px;
  line-height: 1.6;
  overflow-wrap: anywhere;
}
.watch-action { display: inline-flex; align-items: center; gap: 8px; margin-top: 24px; border-radius: 8px; padding: 12px 16px; background: var(--accent); color: #233429; font-size: 14px; font-weight: 800; }
.featured-video:hover .watch-action { background: #e9f5b3; }
.featured-stats { margin-top: auto; padding-top: 23px; font-variant-numeric: tabular-nums; color: #d4dfc7; }
.featured-stats b { color: #fff; margin-right: 3px; }
.featured-cover { min-height: 210px; }
.featured-cover::after { content: ""; position: absolute; inset: 0; background: linear-gradient(90deg, #132a2260, transparent 35%); }
.featured-video + .video-grid { margin-top: 24px; }
@media (max-width: 640px) {
  .discovery-filters { grid-template-columns: 1fr 1fr auto; gap: 8px; }
  .discovery-filters > .el-input { grid-column: 1 / -1; }
  .discovery-filters .el-button { padding-inline: 13px; }
  .featured-video { grid-template-columns: minmax(0, 1fr); border-radius: 14px; }
  .featured-cover { grid-row: 1; min-height: 0; aspect-ratio: 16 / 9; }
  .featured-cover::after { background: linear-gradient(0deg, #132a2240, transparent 35%); }
  .featured-copy { padding: 24px; }
  .featured-copy h2 { margin-top: 14px; }
  .featured-stats { padding-top: 18px; }
}
</style>
