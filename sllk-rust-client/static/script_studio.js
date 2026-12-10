(function () {
  var QUIZ_BEST_KEY = "sllk_script_quiz_best_v1";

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
      if (!found) tabName = "quiz";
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
    initQuiz(showToast);
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", boot);
  } else {
    boot();
  }
})();
