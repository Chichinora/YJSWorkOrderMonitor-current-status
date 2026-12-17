<template>
  <nav aria-label="breadcrumb" v-if="breadcrumbs.length > 1">
    <ol class="breadcrumb">
      <li v-for="(item, index) in breadcrumbs" :key="index" class="breadcrumb-item">
        <router-link v-if="index < breadcrumbs.length - 1" :to="item.path">{{ item.name }}</router-link>
        <span v-else>{{ item.name }}</span>
      </li>
    </ol>
  </nav>
</template>

<script>
export default {
  name: 'Breadcrumb',
  computed: {
    breadcrumbs() {
      const crumbs = [];
      const matched = this.$route.matched;

      // 永遠以「首頁」開頭（如果目前不在首頁）
      if (this.$route.path !== '/') {
        crumbs.push({ name: '首頁', path: '/' });
      }

      // 從 matched 陣列中取出每一層的 breadcrumb
      for (const record of matched) {
        if (record.meta && record.meta.breadcrumb) {
          crumbs.push({
            name: record.meta.breadcrumb,
            path: record.path || '/',
          });
        }
      }

      return crumbs;
    }
  }
};
</script>

<style scoped>
.breadcrumb {
  display: flex;
  list-style: none;
  padding: 0.75rem 1rem;
  margin: 0;
  background-color: #f8f9fa;
  border-radius: 0.25rem;
}
.breadcrumb-item {
  display: flex;
  align-items: center;
}
.breadcrumb-item + .breadcrumb-item::before {
  content: '>';
  display: inline-block;
  padding: 0 0.5rem;
  color: #6c757d;
}
.breadcrumb-item a {
  text-decoration: none;
  color: #B65C1F;
}
.breadcrumb-item a:hover {
    text-decoration: underline;
}
.breadcrumb-item span {
  color: #6c757d;
  font-weight: bold;
}
</style>
