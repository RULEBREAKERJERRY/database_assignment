import { createApp } from 'vue'
import { createPinia } from 'pinia'
import ElementPlus from 'element-plus'
import zhCn from 'element-plus/es/locale/lang/zh-cn'
import 'element-plus/dist/index.css'
import 'element-plus/theme-chalk/dark/css-vars.css'
import App from './App.vue'
import router from './router'
import './assets/main.css'
import './assets/themes/dark.css'
import { useThemeStore } from './stores/theme'

// 指定中文语言包，否则分页控件会显示 Total / Go to 等英文文案。
const pinia = createPinia()
useThemeStore(pinia)
createApp(App).use(pinia).use(router).use(ElementPlus, { locale: zhCn }).mount('#app')
