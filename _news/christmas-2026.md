---
title: Merry Christmas from the Wurst team!
excerpt: WurstScript 2.2.2 speeds up repeated type checks on large maps.
date: 2026-12-24
image: /assets/images/news/christmas-2026.webp
layout: newsarticle
author: Frotty
---

We’ve released [WurstScript 2.2.2](https://github.com/wurstscript/WurstScript/releases/tag/v2.2.2). With the latest version of Grill, `grill typecheck` keeps your project in memory between runs. If you only change a function body, the compiler can reuse much of its previous work.

We compared 2.2.2 with 2.2.1 on two large maps on Windows. After a function body edit, the median type check time fell from **22.0 to 5.8 seconds** on one map and from **12.4 to 2.6 seconds** on the other.

To update, open the VS Code Command Palette and run **Install or update your Wurstscript installation**.

Thank you to everyone who shared a map, reported a bug or helped another mapmaker this year. We wish you a merry Christmas and a happy New Year!
