(function () {
  var BOOKMARKS_KEY = "sllk_bookmarks_v1";
  var HISTORY_KEY = "sllk_history_v1";
  var MAX_BOOKMARKS = 24;
  var MAX_HISTORY = 12;

  function readList(key) {
    try {
      var raw = localStorage.getItem(key);
      if (!raw) return [];
      var parsed = JSON.parse(raw);
      return Array.isArray(parsed) ? parsed : [];
    } catch (e) {
      return [];
    }
  }

  function writeList(key, list) {
    try {
      localStorage.setItem(key, JSON.stringify(list));
    } catch (e) {}
  }

  function itemKey(kind, id) {
    return (kind || "") + ":" + (id || "");
  }

  function isBookmarked(kind, id) {
    var target = itemKey(kind, id);
    return readList(BOOKMARKS_KEY).some(function (b) {
      return itemKey(b.kind, b.id) === target;
    });
  }

  function toggleBookmark(item) {
    var list = readList(BOOKMARKS_KEY);
    var target = itemKey(item.kind, item.id);
    var idx = list.findIndex(function (b) {
      return itemKey(b.kind, b.id) === target;
    });
    var savedNow = false;
    if (idx !== -1) {
      list.splice(idx, 1);
    } else {
      list.unshift({
        kind: item.kind,
        id: item.id,
        title: item.title,
        url: item.url,
        meta: item.meta || "",
        savedAt: Date.now()
      });
      if (list.length > MAX_BOOKMARKS) list.length = MAX_BOOKMARKS;
      savedNow = true;
    }
    writeList(BOOKMARKS_KEY, list);
    return savedNow;
  }

  function upsertHistory(item, progress, scrollY) {
    var list = readList(HISTORY_KEY);
    var target = itemKey(item.kind, item.id);
    var existing = list.find(function (h) {
      return itemKey(h.kind, h.id) === target;
    });
    var filtered = list.filter(function (h) {
      return itemKey(h.kind, h.id) !== target;
    });
    var bestProgress = typeof progress === "number"
      ? progress
      : (existing && typeof existing.progress === "number" ? existing.progress : null);
    var bestScroll = typeof scrollY === "number"
      ? scrollY
      : (existing && typeof existing.scrollY === "number" ? existing.scrollY : 0);

    filtered.unshift({
      kind: item.kind,
      id: item.id,
      title: item.title,
      url: item.url,
      meta: item.meta || "",
      progress: bestProgress,
      scrollY: bestScroll,
      updatedAt: Date.now()
    });
    if (filtered.length > MAX_HISTORY) filtered.length = MAX_HISTORY;
    writeList(HISTORY_KEY, filtered);
  }

  function bookmarkSvg(filled) {
    var svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
    svg.setAttribute("width", "14");
    svg.setAttribute("height", "14");
    svg.setAttribute("viewBox", "0 0 24 24");
    svg.setAttribute("aria-hidden", "true");
    svg.setAttribute("fill", filled ? "currentColor" : "none");
    svg.setAttribute("stroke", "currentColor");
    svg.setAttribute("stroke-width", "2");
    svg.setAttribute("stroke-linecap", "round");
    svg.setAttribute("stroke-linejoin", "round");
    var path = document.createElementNS("http://www.w3.org/2000/svg", "path");
    path.setAttribute("d", "M19 21l-7-5-7 5V5a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2z");
    svg.appendChild(path);
    return svg;
  }

  function updateToggleButtons(kind, id) {
    var saved = isBookmarked(kind, id);
    document.querySelectorAll("[data-bookmark-toggle]").forEach(function (btn) {
      btn.classList.toggle("is-saved", saved);
      btn.setAttribute("aria-pressed", saved ? "true" : "false");
      btn.textContent = "";
      btn.appendChild(bookmarkSvg(saved));
      var label = document.createElement("span");
      label.textContent = saved ? "Saved" : "Bookmark";
      btn.appendChild(label);
    });
  }

  function updateCardBadges() {
    document.querySelectorAll("[data-bookmark-badge]").forEach(function (el) {
      var kind = el.getAttribute("data-kind") || "";
      var id = el.getAttribute("data-id") || "";
      var saved = isBookmarked(kind, id);
      el.classList.toggle("is-saved", saved);
      el.hidden = !saved;
    });
  }

  function renderContinueShelf() {
    var section = document.getElementById("continue-reading-section");
    var grid = document.getElementById("continue-reading-grid");
    if (!section || !grid) return;

    var bookmarks = readList(BOOKMARKS_KEY);
    var history = readList(HISTORY_KEY);
    var map = Object.create(null);
    var combined = [];

    history.forEach(function (h) {
      var k = itemKey(h.kind, h.id);
      if (!map[k]) {
        map[k] = {
          kind: h.kind,
          id: h.id,
          title: h.title,
          url: h.url,
          meta: h.meta,
          progress: h.progress,
          scrollY: h.scrollY || 0,
          bookmarked: false,
          ts: h.updatedAt || 0
        };
        combined.push(map[k]);
      }
    });

    bookmarks.forEach(function (b) {
      var k = itemKey(b.kind, b.id);
      if (map[k]) {
        map[k].bookmarked = true;
        map[k].ts = Math.max(map[k].ts, b.savedAt || 0);
      } else {
        map[k] = {
          kind: b.kind,
          id: b.id,
          title: b.title,
          url: b.url,
          meta: b.meta,
          progress: null,
          scrollY: 0,
          bookmarked: true,
          ts: b.savedAt || 0
        };
        combined.push(map[k]);
      }
    });

    combined.sort(function (a, b) {
      if (a.bookmarked !== b.bookmarked) return a.bookmarked ? -1 : 1;
      return (b.ts || 0) - (a.ts || 0);
    });

    var top = combined.slice(0, 3);
    grid.textContent = "";
    if (top.length === 0) {
      section.style.display = "none";
      return;
    }

    top.forEach(function (entry) {
      var card = document.createElement("article");
      card.className = "continue-card";

      var topRow = document.createElement("div");
      topRow.className = "continue-card-top";

      var badge = document.createElement("span");
      badge.className = entry.kind === "pdf" ? "continue-kind continue-kind--pdf" : "continue-kind";
      badge.textContent = entry.kind === "pdf" ? "PDF Library" : "ARTICLE";
      topRow.appendChild(badge);

      var bmBtn = document.createElement("button");
      bmBtn.type = "button";
      bmBtn.className = "continue-bm-btn" + (entry.bookmarked ? " is-saved" : "");
      bmBtn.title = entry.bookmarked ? "Remove bookmark" : "Bookmark";
      bmBtn.setAttribute("aria-label", entry.bookmarked ? "Remove bookmark" : "Bookmark");
      bmBtn.appendChild(bookmarkSvg(entry.bookmarked));
      bmBtn.addEventListener("click", function (ev) {
        ev.preventDefault();
        ev.stopPropagation();
        toggleBookmark(entry);
        renderContinueShelf();
        updateCardBadges();
      });
      topRow.appendChild(bmBtn);
      card.appendChild(topRow);

      var targetHref = entry.url || (entry.kind === "pdf" ? "/library/" + entry.id : "/articles/" + entry.id);
      if (entry.kind === "article" && entry.progress >= 5 && entry.progress < 96 && entry.scrollY > 80) {
        targetHref += "#resume";
      }

      var titleLink = document.createElement("a");
      titleLink.className = "continue-title";
      titleLink.href = targetHref;
      titleLink.textContent = entry.title || entry.id;
      card.appendChild(titleLink);

      var foot = document.createElement("a");
      foot.className = "continue-foot";
      foot.href = targetHref;
      var pct = typeof entry.progress === "number" ? Math.round(entry.progress) : null;
      if (entry.kind === "pdf") {
        foot.textContent = entry.bookmarked ? "Bookmarked \u2022 Open \u2192" : "Last opened \u2022 Open \u2192";
      } else if (pct !== null && pct >= 5 && pct < 96) {
        foot.textContent = pct + "% read \u2022 Resume \u2192";
      } else if (pct !== null && pct >= 96) {
        foot.textContent = "Finished \u2022 Read again \u2192";
      } else {
        foot.textContent = entry.bookmarked ? "Bookmarked \u2022 Read \u2192" : "Recently opened \u2022 Read \u2192";
      }
      card.appendChild(foot);

      if (entry.kind === "article" && pct !== null && pct > 0) {
        var track = document.createElement("div");
        track.className = "continue-progress-track";
        var fill = document.createElement("div");
        fill.className = "continue-progress-fill";
        fill.style.width = Math.min(100, Math.max(4, pct)) + "%";
        track.appendChild(fill);
        card.appendChild(track);
      }

      grid.appendChild(card);
    });

    section.style.display = "block";
  }

  function initActiveItem() {
    var host = document.querySelector("[data-reader-item]");
    if (!host) return;

    var item = {
      kind: host.getAttribute("data-kind") || "article",
      id: host.getAttribute("data-id") || "",
      title: host.getAttribute("data-title") || document.title,
      url: host.getAttribute("data-url") || window.location.pathname,
      meta: host.getAttribute("data-meta") || ""
    };
    if (!item.id) return;

    updateToggleButtons(item.kind, item.id);
    document.querySelectorAll("[data-bookmark-toggle]").forEach(function (btn) {
      btn.addEventListener("click", function () {
        toggleBookmark(item);
        updateToggleButtons(item.kind, item.id);
      });
    });

    if (item.kind === "pdf") {
      upsertHistory(item, null, 0);
      return;
    }

    var historyList = readList(HISTORY_KEY);
    var existing = historyList.find(function (h) {
      return itemKey(h.kind, h.id) === itemKey(item.kind, item.id);
    });
    if (window.location.hash === "#resume" && existing && existing.scrollY > 80) {
      setTimeout(function () {
        window.scrollTo({ top: existing.scrollY, behavior: "smooth" });
      }, 120);
    }

    upsertHistory(item, existing ? existing.progress : 2, existing ? existing.scrollY : 0);

    var saveTimer = null;
    function saveScroll() {
      var doc = document.documentElement;
      var max = doc.scrollHeight - doc.clientHeight;
      var pct = max > 0 ? Math.min(100, Math.max(0, Math.round((window.scrollY / max) * 100))) : 100;
      upsertHistory(item, pct, Math.round(window.scrollY));
    }

    window.addEventListener("scroll", function () {
      if (saveTimer) clearTimeout(saveTimer);
      saveTimer = setTimeout(saveScroll, 400);
    }, { passive: true });
    window.addEventListener("pagehide", saveScroll);
  }

  function initCopyButtons() {
    document.querySelectorAll("[data-copy-link]").forEach(function (btn) {
      btn.addEventListener("click", function () {
        if (!navigator.clipboard) return;
        navigator.clipboard.writeText(window.location.href).then(function () {
          var prev = btn.textContent;
          btn.textContent = "Copied";
          setTimeout(function () {
            btn.textContent = prev;
          }, 1600);
        });
      });
    });
  }

  function initClearButton() {
    var clearBtn = document.getElementById("continue-reading-clear");
    if (!clearBtn) return;
    clearBtn.addEventListener("click", function () {
      try {
        localStorage.removeItem(BOOKMARKS_KEY);
        localStorage.removeItem(HISTORY_KEY);
      } catch (e) {}
      renderContinueShelf();
      updateCardBadges();
    });
  }

  function boot() {
    initActiveItem();
    initCopyButtons();
    initClearButton();
    renderContinueShelf();
    updateCardBadges();
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", boot);
  } else {
    boot();
  }
})();
