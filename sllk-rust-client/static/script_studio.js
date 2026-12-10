(function () {
  var QUIZ_BEST_KEY = "sllk_script_quiz_best_v1";

  var THEMES = {
    obsidian: {
      bg1: "#1c1810",
      bg2: "#0d0c09",
      border: "#e5a94c",
      borderSoft: "rgba(229, 169, 76, 0.32)",
      accent: "#e5a94c",
      primary: "#f5efe6",
      secondary: "#cfc3af",
      muted: "#9a8f7c",
      pillBg: "rgba(229, 169, 76, 0.14)"
    },
    ivory: {
      bg1: "#fdf9f1",
      bg2: "#efe6d4",
      border: "#9a5b13",
      borderSoft: "rgba(154, 91, 19, 0.28)",
      accent: "#9a5b13",
      primary: "#151411",
      secondary: "#474035",
      muted: "#706758",
      pillBg: "rgba(154, 91, 19, 0.1)"
    },
    crimson: {
      bg1: "#2a1215",
      bg2: "#13080a",
      border: "#f0b963",
      borderSoft: "rgba(240, 185, 99, 0.34)",
      accent: "#f0b963",
      primary: "#fbf3e8",
      secondary: "#dbc6b4",
      muted: "#b09684",
      pillBg: "rgba(240, 185, 99, 0.14)"
    }
  };

  function slugify(text) {
    return (text || "meetei-mayek")
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, "-")
      .replace(/^-+|-+$/g, "") || "card";
  }

  function initTabsAndToast() {
    var toast = document.getElementById("studio-toast");
    var toastTimer = null;
    function showToast(msg) {
      if (!toast) return;
      toast.textContent = msg;
      toast.classList.add("is-shown");
      clearTimeout(toastTimer);
      toastTimer = setTimeout(function () {
        toast.classList.remove("is-shown");
      }, 1700);
    }

    function activateTab(tabName) {
      var found = false;
      document.querySelectorAll(".studio-tab").forEach(function (t) {
        var match = t.getAttribute("data-tab") === tabName;
        t.classList.toggle("is-active", match);
        if (match) found = true;
      });
      if (!found) tabName = "name-card";
      document.querySelectorAll(".studio-panel").forEach(function (p) {
        p.classList.toggle("is-active", p.getAttribute("data-panel") === tabName);
      });
    }

    document.querySelectorAll(".studio-tab").forEach(function (btn) {
      btn.addEventListener("click", function () {
        var tab = btn.getAttribute("data-tab");
        activateTab(tab);
        try { history.replaceState(null, "", "#" + tab); } catch (e) {}
      });
    });

    document.querySelectorAll("[data-jump-tab]").forEach(function (btn) {
      btn.addEventListener("click", function () {
        var tab = btn.getAttribute("data-jump-tab");
        activateTab(tab);
        try { history.replaceState(null, "", "#" + tab); } catch (e) {}
        var tabsEl = document.querySelector(".studio-tabs");
        if (tabsEl) tabsEl.scrollIntoView({ behavior: "smooth", block: "start" });
      });
    });

    if (window.location.hash) {
      activateTab(window.location.hash.slice(1));
    }

    window.SLLKStudioToast = showToast;
    return showToast;
  }

  function initNameCard(showToast) {
    var input = document.getElementById("nc-name-input");
    var subtitleInput = document.getElementById("nc-subtitle-input");
    var canvas = document.getElementById("nc-canvas");
    var pukokPreview = document.getElementById("nc-pukok-out");
    var previewNote = document.getElementById("nc-preview-note");
    var copyPukokBtn = document.getElementById("nc-copy-pukok");
    var downloadBtn = document.getElementById("nc-download-btn");
    var nativeShareBtn = document.getElementById("nc-native-share");
    var waShareLink = document.getElementById("nc-wa-share");
    var fbShareLink = document.getElementById("nc-fb-share");

    if (!input || !canvas) return;
    var ctx = canvas.getContext("2d");

    var state = {
      hasInput: false,
      roman: "Kangleipak",
      pukok: "",
      subtitle: "Meetei Mayek Heritage",
      theme: "obsidian"
    };

    var watermarkImg = null;
    var tintedWatermarks = Object.create(null);

    function getTintedWatermark(color) {
      if (!watermarkImg) return null;
      if (tintedWatermarks[color]) return tintedWatermarks[color];
      try {
        var off = document.createElement("canvas");
        off.width = 560;
        off.height = 560;
        var octx = off.getContext("2d");
        octx.drawImage(watermarkImg, 0, 0, off.width, off.height);
        octx.globalCompositeOperation = "source-in";
        octx.fillStyle = color;
        octx.fillRect(0, 0, off.width, off.height);
        tintedWatermarks[color] = off;
        return off;
      } catch (e) {
        return null;
      }
    }

    var wm = new Image();
    wm.onload = function () {
      watermarkImg = wm;
      renderCanvas();
    };
    wm.src = "/assets/kanglasha-mark.svg";

    if (nativeShareBtn && navigator.share) {
      nativeShareBtn.style.display = "inline-flex";
    }

    function fitFontSize(text, fontTemplate, maxWidth, startPx, minPx) {
      var size = startPx;
      while (size >= minPx) {
        ctx.font = fontTemplate.replace("{size}", String(size));
        if (ctx.measureText(text).width <= maxWidth) return size;
        size -= 4;
      }
      return minPx;
    }

    function drawWrapped(text, cx, startY, maxWidth, lineHeight, font) {
      ctx.font = font;
      var words = (text || "").split(/\s+/).filter(Boolean);
      if (words.length === 0) return startY;
      var lines = [];
      var current = words[0];
      for (var i = 1; i < words.length; i++) {
        var test = current + " " + words[i];
        if (ctx.measureText(test).width <= maxWidth) {
          current = test;
        } else {
          lines.push(current);
          current = words[i];
        }
      }
      lines.push(current);
      if (lines.length > 3) lines.length = 3;

      var totalH = lines.length * lineHeight;
      var y = startY - totalH / 2 + lineHeight * 0.72;
      lines.forEach(function (ln) {
        ctx.fillText(ln, cx, y);
        y += lineHeight;
      });
      return y;
    }

    function renderCanvas() {
      var theme = THEMES[state.theme] || THEMES.obsidian;
      var w = canvas.width;
      var h = canvas.height;
      var cx = w / 2;

      var grad = ctx.createRadialGradient(cx, h * 0.42, 40, cx, h * 0.5, w * 0.78);
      grad.addColorStop(0, theme.bg1);
      grad.addColorStop(1, theme.bg2);
      ctx.fillStyle = grad;
      ctx.fillRect(0, 0, w, h);

      // Subtle Kanglasha emblem watermark behind calligraphy
      var tinted = getTintedWatermark(theme.accent);
      if (tinted) {
        ctx.save();
        ctx.globalAlpha = state.theme === "ivory" ? 0.08 : 0.095;
        ctx.drawImage(tinted, cx - 280, 260, 560, 560);
        ctx.restore();
      }

      // Double cultural border frame
      ctx.strokeStyle = theme.border;
      ctx.lineWidth = 4;
      ctx.strokeRect(42, 42, w - 84, h - 84);

      ctx.strokeStyle = theme.borderSoft;
      ctx.lineWidth = 2;
      ctx.strokeRect(62, 62, w - 124, h - 124);

      // Corner accent ticks
      var corners = [
        [62, 62, 1, 1],
        [w - 62, 62, -1, 1],
        [62, h - 62, 1, -1],
        [w - 62, h - 62, -1, -1]
      ];
      ctx.strokeStyle = theme.accent;
      ctx.lineWidth = 5;
      corners.forEach(function (c) {
        ctx.beginPath();
        ctx.moveTo(c[0], c[1] + c[3] * 26);
        ctx.lineTo(c[0], c[1]);
        ctx.lineTo(c[0] + c[2] * 26, c[1]);
        ctx.stroke();
      });

      // Top eyebrow crest
      ctx.textAlign = "center";
      ctx.fillStyle = theme.accent;
      ctx.font = "700 26px Inter, sans-serif";
      ctx.fillText("SLLK  \u2022  MEETEI MAYEK STUDIO", cx, 148);

      // Subtle divider bar
      ctx.fillStyle = theme.borderSoft;
      ctx.fillRect(cx - 110, 174, 220, 2);

      // Subtitle badge
      var subText = state.subtitle || "Meetei Mayek Heritage";
      ctx.font = "600 26px Inter, sans-serif";
      var badgeW = Math.min(w - 220, Math.max(260, ctx.measureText(subText).width + 64));
      ctx.fillStyle = theme.pillBg;
      ctx.beginPath();
      if (ctx.roundRect) {
        ctx.roundRect(cx - badgeW / 2, 228, badgeW, 52, 26);
      } else {
        ctx.rect(cx - badgeW / 2, 228, badgeW, 52);
      }
      ctx.fill();
      ctx.strokeStyle = theme.borderSoft;
      ctx.lineWidth = 1.5;
      ctx.stroke();
      ctx.fillStyle = theme.secondary;
      ctx.fillText(subText, cx, 263);

      // Main Pukok Eeyek calligraphy display
      var mainText = state.pukok || state.roman;
      var mainFontTpl = "400 {size}px 'Pukok Eeyek', sans-serif";

      ctx.fillStyle = theme.primary;
      var mainPx = fitFontSize(mainText, mainFontTpl, w - 190, 118, 52);
      drawWrapped(
        mainText,
        cx,
        500,
        w - 190,
        mainPx * 1.24,
        mainFontTpl.replace("{size}", String(mainPx))
      );

      // Romanized name below
      ctx.fillStyle = theme.accent;
      var romanLabel = state.roman || "Kangleipak";
      var romanPx = fitFontSize(romanLabel, "600 {size}px Newsreader, Georgia, serif", w - 220, 48, 28);
      ctx.font = "600 " + romanPx + "px Newsreader, Georgia, serif";
      ctx.fillText(romanLabel, cx, 692);

      // Bottom viral watermark pill
      ctx.fillStyle = theme.borderSoft;
      ctx.fillRect(140, 822, w - 280, 2);

      ctx.fillStyle = theme.primary;
      ctx.font = "600 28px Inter, sans-serif";
      ctx.fillText("Write your name in Meetei Mayek", cx, 886);

      ctx.fillStyle = theme.accent;
      ctx.font = "700 26px Inter, sans-serif";
      ctx.fillText("sllk.org/script", cx, 932);
    }

    function updateShareLinks() {
      var shareUrl = "https://sllk.org/script#name-card";
      var msg = 'Look at my name "' + state.roman + '" in traditional Meetei Mayek (Pukok Eeyek)! Create your own Name Card for free at ' + shareUrl;
      if (waShareLink) {
        waShareLink.href = "https://wa.me/?text=" + encodeURIComponent(msg);
      }
      if (fbShareLink) {
        fbShareLink.href = "https://www.facebook.com/sharer/sharer.php?u=" + encodeURIComponent(shareUrl);
      }
    }

    var fetchTimer = null;
    var reqSeq = 0;

    function syncTransliteration() {
      var raw = (input.value || "").trim().slice(0, 40);
      state.hasInput = raw.length > 0;
      state.roman = state.hasInput ? raw : "Kangleipak";
      state.subtitle = ((subtitleInput ? subtitleInput.value : "") || "Meetei Mayek Heritage").trim().slice(0, 36);
      if (previewNote) {
        previewNote.textContent = state.hasInput
          ? "1080 \u00d7 1080 HD PNG \u2022 Ready for WhatsApp Status & Stories"
          : "Sample preview \u2022 Type your name above to customize";
      }
      var mySeq = ++reqSeq;

      fetch("/api/transliterate", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ text: state.roman })
      })
        .then(function (r) { return r.ok ? r.json() : null; })
        .then(function (data) {
          if (!data || mySeq !== reqSeq) return;
          state.pukok = data.pukok || "";
          if (pukokPreview) {
            if (state.hasInput) {
              pukokPreview.className = "pukok-font";
              pukokPreview.style.fontSize = "1.55rem";
              pukokPreview.style.color = "var(--accent)";
              pukokPreview.textContent = state.pukok;
            } else {
              pukokPreview.className = "";
              pukokPreview.style.fontSize = "0.9rem";
              pukokPreview.style.color = "var(--text-muted)";
              pukokPreview.textContent = "Type your name above to preview Pukok Eeyek...";
            }
          }
          updateShareLinks();
          renderCanvas();
        })
        .catch(function () {
          renderCanvas();
        });
    }

    function scheduleSync() {
      clearTimeout(fetchTimer);
      fetchTimer = setTimeout(syncTransliteration, 160);
    }

    input.addEventListener("input", scheduleSync);
    if (subtitleInput) subtitleInput.addEventListener("input", scheduleSync);

    document.querySelectorAll("[data-nc-preset]").forEach(function (btn) {
      btn.addEventListener("click", function () {
        input.value = btn.getAttribute("data-nc-preset") || "";
        syncTransliteration();
      });
    });

    document.querySelectorAll("[data-nc-theme]").forEach(function (btn) {
      btn.addEventListener("click", function () {
        state.theme = btn.getAttribute("data-nc-theme") || "obsidian";
        document.querySelectorAll("[data-nc-theme]").forEach(function (b) {
          b.classList.toggle("is-active", b === btn);
        });
        renderCanvas();
      });
    });

    if (copyPukokBtn) {
      copyPukokBtn.addEventListener("click", function () {
        var text = state.pukok || "";
        if (text && navigator.clipboard) {
          navigator.clipboard.writeText(text).then(function () {
            showToast("Copied Pukok text: " + text);
          });
        }
      });
    }

    if (downloadBtn) {
      downloadBtn.addEventListener("click", function () {
        try {
          var url = canvas.toDataURL("image/png");
          var a = document.createElement("a");
          a.href = url;
          a.download = "meetei-mayek-" + slugify(state.roman) + ".png";
          document.body.appendChild(a);
          a.click();
          document.body.removeChild(a);
          showToast("Downloaded Name Card PNG");
        } catch (e) {}
      });
    }

    if (nativeShareBtn) {
      nativeShareBtn.addEventListener("click", function () {
        if (!canvas.toBlob || !navigator.share) return;
        canvas.toBlob(function (blob) {
          if (!blob) return;
          var file = new File([blob], "meetei-mayek-" + slugify(state.roman) + ".png", { type: "image/png" });
          var payload = {
            title: state.roman + " in Meetei Mayek (Pukok Eeyek)",
            text: 'My name "' + state.roman + '" in traditional Pukok Eeyek calligraphy! Create yours at https://sllk.org/script#name-card',
            url: "https://sllk.org/script#name-card"
          };
          if (navigator.canShare && navigator.canShare({ files: [file] })) {
            payload.files = [file];
          }
          navigator.share(payload).catch(function () {});
        }, "image/png");
      });
    }

    // Ensure local custom fonts are loaded before first canvas paint
    var fontPromises = [];
    if (document.fonts && document.fonts.load) {
      fontPromises.push(document.fonts.load("400 72px 'Pukok Eeyek'"));
      fontPromises.push(document.fonts.ready);
    }
    Promise.all(fontPromises).catch(function () {}).then(syncTransliteration);
  }

  function collectGlyphBank() {
    function readPanel(panelName, kind) {
      var list = [];
      var panel = document.querySelector('[data-panel="' + panelName + '"]');
      if (!panel) return list;
      panel.querySelectorAll(".glyph-card").forEach(function (card) {
        var uniEl = card.querySelector(".glyph-uni");
        var nameEl = card.querySelector(".glyph-name");
        var meanEl = card.querySelector(".glyph-meaning");
        var glyph = uniEl ? uniEl.textContent.trim() : "";
        var rawName = nameEl ? nameEl.textContent.trim().replace(/^\(|\)$/g, "") : "";
        var meaning = meanEl ? meanEl.textContent.trim() : "";
        if (glyph && rawName) {
          list.push({ kind: kind, glyph: glyph, label: rawName, meaning: meaning });
        }
      });
      return list;
    }

    return {
      letters: readPanel("roots", "letter").concat(readPanel("lom", "letter")).concat(readPanel("lolsum", "letter")),
      roots: readPanel("roots", "letter"),
      numerals: readPanel("cheishing", "numeral")
    };
  }

  function shuffle(arr) {
    var copy = arr.slice();
    for (var i = copy.length - 1; i > 0; i--) {
      var j = Math.floor(Math.random() * (i + 1));
      var tmp = copy[i];
      copy[i] = copy[j];
      copy[j] = tmp;
    }
    return copy;
  }

  function initQuiz(showToast) {
    var startView = document.getElementById("quiz-start-view");
    var playView = document.getElementById("quiz-play-view");
    var endView = document.getElementById("quiz-end-view");
    var startBtn = document.getElementById("quiz-start-btn");
    var replayBtn = document.getElementById("quiz-replay-btn");
    var bestBadge = document.getElementById("quiz-best-badge");

    if (!startView || !playView || !endView || !startBtn) return;

    var bank = collectGlyphBank();
    var mode = "mixed";
    var TOTAL_Q = 10;
    var ROUND_SECS = 60;

    var timerId = null;
    var timeLeft = ROUND_SECS;
    var questions = [];
    var qIndex = 0;
    var score = 0;
    var streak = 0;
    var bestStreak = 0;
    var locked = false;

    function getBest() {
      try { return parseInt(localStorage.getItem(QUIZ_BEST_KEY) || "0", 10) || 0; } catch (e) { return 0; }
    }

    function setBest(val) {
      try { localStorage.setItem(QUIZ_BEST_KEY, String(val)); } catch (e) {}
    }

    function refreshBestBadge() {
      if (!bestBadge) return;
      var best = getBest();
      bestBadge.textContent = best > 0 ? "Personal Best: " + best + " / " + TOTAL_Q : "10 Questions \u2022 60 Seconds";
    }
    refreshBestBadge();

    document.querySelectorAll("[data-quiz-mode]").forEach(function (btn) {
      btn.addEventListener("click", function () {
        mode = btn.getAttribute("data-quiz-mode") || "mixed";
        document.querySelectorAll("[data-quiz-mode]").forEach(function (b) {
          b.classList.toggle("is-active", b === btn);
        });
      });
    });

    function buildPool() {
      if (mode === "roots") return bank.roots;
      if (mode === "numerals") return bank.numerals;
      return bank.roots.concat(bank.numerals);
    }

    function buildRoundQuestions() {
      var pool = buildPool();
      var chosen = shuffle(pool).slice(0, TOTAL_Q);
      return chosen.map(function (target) {
        var sameKind = pool.filter(function (item) {
          return item.kind === target.kind && item.label !== target.label;
        });
        var distractors = shuffle(sameKind).slice(0, 3);
        var options = shuffle([target].concat(distractors));
        return { target: target, options: options };
      });
    }

    function finishRound() {
      clearInterval(timerId);
      timerId = null;
      playView.style.display = "none";
      endView.style.display = "flex";

      var pct = Math.round((score / TOTAL_Q) * 100);
      var prevBest = getBest();
      if (score > prevBest) setBest(score);
      refreshBestBadge();

      var scoreEl = document.getElementById("quiz-final-score");
      var summaryEl = document.getElementById("quiz-final-summary");
      var waEl = document.getElementById("quiz-share-wa");
      var fbEl = document.getElementById("quiz-share-fb");
      var copyEl = document.getElementById("quiz-copy-result");

      if (scoreEl) scoreEl.textContent = score + " / " + TOTAL_Q + " (" + pct + "%)";
      if (summaryEl) {
        var tier = score >= 9
          ? "Master of Meetei Mayek!"
          : (score >= 6 ? "Great progress! Keep practicing Puyas & digits." : "Good start! Explore the roots tab and try again.");
        summaryEl.textContent = tier + " Best streak: " + bestStreak + " \u2022 Time left: " + timeLeft + "s.";
      }

      var quizUrl = "https://sllk.org/script#quiz";
      var msg = "I scored " + score + "/" + TOTAL_Q + " (" + pct + "%) on the SLLK Meetei Mayek 60s Challenge! Can you beat my score? " + quizUrl;
      if (waEl) waEl.href = "https://wa.me/?text=" + encodeURIComponent(msg);
      if (fbEl) fbEl.href = "https://www.facebook.com/sharer/sharer.php?u=" + encodeURIComponent(quizUrl);
      if (copyEl) {
        copyEl.onclick = function () {
          if (navigator.clipboard) {
            navigator.clipboard.writeText(msg).then(function () {
              showToast("Quiz score copied!");
            });
          }
        };
      }
    }

    function renderQuestion() {
      if (qIndex >= questions.length) {
        finishRound();
        return;
      }
      locked = false;
      var q = questions[qIndex];
      var progressEl = document.getElementById("quiz-progress");
      var scoreLiveEl = document.getElementById("quiz-score-live");
      var glyphEl = document.getElementById("quiz-glyph");
      var promptEl = document.getElementById("quiz-prompt");
      var optsEl = document.getElementById("quiz-options");
      var feedbackEl = document.getElementById("quiz-feedback");

      if (progressEl) progressEl.textContent = "Question " + (qIndex + 1) + " / " + TOTAL_Q;
      if (scoreLiveEl) scoreLiveEl.textContent = "Score: " + score + (streak >= 2 ? " \u2022 Streak " + streak : "");
      if (glyphEl) glyphEl.textContent = q.target.glyph;
      if (promptEl) promptEl.textContent = q.target.kind === "numeral" ? "Identify this Cheishing numeral:" : "Identify this Meetei Mayek letter:";
      if (feedbackEl) feedbackEl.textContent = "";

      if (optsEl) {
        optsEl.textContent = "";
        q.options.forEach(function (opt) {
          var btn = document.createElement("button");
          btn.type = "button";
          btn.className = "quiz-option-btn";
          btn.textContent = opt.label;
          btn.addEventListener("click", function () {
            if (locked) return;
            locked = true;
            var correct = opt.label === q.target.label;
            if (correct) {
              score += 1;
              streak += 1;
              if (streak > bestStreak) bestStreak = streak;
              btn.classList.add("is-correct");
              if (feedbackEl) feedbackEl.textContent = "Correct! " + q.target.label + (q.target.meaning ? " \u2014 " + q.target.meaning : "");
            } else {
              streak = 0;
              btn.classList.add("is-wrong");
              optsEl.querySelectorAll(".quiz-option-btn").forEach(function (b) {
                if (b.textContent === q.target.label) b.classList.add("is-correct");
              });
              if (feedbackEl) feedbackEl.textContent = "Answer: " + q.target.label + (q.target.meaning ? " \u2014 " + q.target.meaning : "");
            }
            setTimeout(function () {
              qIndex += 1;
              renderQuestion();
            }, 720);
          });
          optsEl.appendChild(btn);
        });
      }
    }

    function startRound() {
      questions = buildRoundQuestions();
      if (questions.length === 0) return;
      qIndex = 0;
      score = 0;
      streak = 0;
      bestStreak = 0;
      timeLeft = ROUND_SECS;

      startView.style.display = "none";
      endView.style.display = "none";
      playView.style.display = "flex";

      var timerEl = document.getElementById("quiz-timer");
      if (timerEl) timerEl.textContent = timeLeft + "s";

      clearInterval(timerId);
      timerId = setInterval(function () {
        timeLeft -= 1;
        if (timerEl) timerEl.textContent = Math.max(0, timeLeft) + "s";
        if (timeLeft <= 0) {
          finishRound();
        }
      }, 1000);

      renderQuestion();
    }

    startBtn.addEventListener("click", startRound);
    if (replayBtn) replayBtn.addEventListener("click", startRound);
  }

  function boot() {
    var showToast = initTabsAndToast();
    initNameCard(showToast);
    initQuiz(showToast);
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", boot);
  } else {
    boot();
  }
})();
