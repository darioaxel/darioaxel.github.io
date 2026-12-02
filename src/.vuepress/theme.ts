import { hopeTheme } from "vuepress-theme-hope";

import navbar from "./navbar.js";
import sidebar from "./sidebar.js";

export default hopeTheme({
  hostname: "https://www.darioaxel.dev",

  author: {
    name: "darioaxel",
    url: "https://www.darioaxel.dev",
  },

  logo: "assets/image/space-invader-icon.svg",

  repo: "darioaxel/darioaxel.github.io",

  docsDir: "src",

  // navbar
  navbar,

  // sidebar
  sidebar,

  footer: "darioaxel.dev · Documentación y apuntes para FP",

  displayFooter: true,

  metaLocales: {
    editLink: "Editar esta página en GitHub",
  },

  // These features are enabled for demo, only preserve features you need here
  markdown: {
    mermaid: true,
    align: true,
    attrs: true,
    alert: true,
    codeTabs: true,
    component: true,
    demo: true,
    figure: true,
    gfm: true,
    imgLazyload: true,
    imgSize: true,
    include: true,
    mark: true,
    plantuml: true,
    spoiler: true,
    stylize: [
      {
        matcher: "Recommended",
        replacer: ({ tag }) => {
          if (tag === "em")
            return {
              tag: "Badge",
              attrs: { type: "tip" },
              content: "Recommended",
            };
        },
      },
    ],
    sub: true,
    sup: true,
    tabs: true,
    tasklist: true,
    vPre: true,

   
  },

  plugins: {
    blog: {   
      filter: (page) =>
        page.frontmatter.type === "article",
    article: "/blog/article/",    
    },
    components: {
      components: ["Badge", "VPCard"],
    },

    icon: {
      prefix: "fa6-solid:",
    },

   
  },
});