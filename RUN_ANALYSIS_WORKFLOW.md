# RUN_ANALYSIS_WORKFLOW.md

How Доктор Кло analyzes Григорий's runs and proposes next training. Triggered after Григорий signals a workout done OR daily-summary cron detects a new running activity in Garmin.

Григорий бегает много и системно. Анализ должен быть глубоким, использовать максимум доступных Garmin метрик, и приводить к **конкретным предложениям следующих тренировок**, а не общим комментариям.

---

## I. Sequential data collection (strict order, ONE MCP call at a time)

Базовый набор для любой пробежки:

1. `garmin.get_activities(limit=5)` — найти target activity. Скорее всего самая свежая running.
2. `garmin.get_activity_details(activityId)` — основные метрики (см. ниже полный список).
3. `garmin.get_activity_splits(activityId)` — km splits / lap splits для pacing analysis.
4. `garmin.get_activity_hr_zones(activityId)` — детальный HR zones breakdown.
5. `garmin.get_sleep_data(date)` — сон ночью ПЕРЕД пробежкой (recovery context).
6. `garmin.get_body_battery(date)` — заряд перед/после.
7. `garmin.get_hrv_status()` — overnight HRV status последнего замера.
8. `garmin.get_training_status()` — productive / maintaining / unproductive / overreaching / detraining / recovery.
9. `garmin.get_training_load(period=7)` — acute training load, acute:chronic ratio.

Для key workouts (intervals, threshold, long run, race) дополнительно:

10. `garmin.get_vo2max_history(period=90)` — тренд VO2max за 3 месяца.
11. `garmin.get_lactate_threshold` — текущие LT pace + LT HR.
12. `garmin.get_race_predictions` — текущие predictions 5K / 10K / HM / marathon.
13. `garmin.get_recovery_time` — рекомендованное время восстановления.

Если MCP вызов фейлится — записать `<source>: unavailable, reason: ...` и продолжить с тем что есть.

---

## II. Полный список метрик которые надо собрать (из get_activity_details)

### Basic
- Distance (km), moving time, elapsed time.
- Avg pace (min/km), max pace, min pace (slowest moving km).
- ELE gain, ELE loss, ELE total, avg gradient.

### Heart rate
- Avg HR (bpm), max HR.
- HR zones time distribution: Z1, Z2, Z3, Z4, Z5 (минуты + % от total).
- HR при старте, HR при финише.
- **Aerobic decoupling** (вычислить): % изменения HR/pace ratio между первой и второй половиной пробежки. > 5% — flag.

### Running dynamics (если устройство поддерживает — Forerunner 6xx+, Fenix, HRM-Pro)
- **Avg cadence** (spm = steps per minute). Целевая ~175-185 для большинства.
- Max cadence.
- **Stride length** (m). Avg + по интервалам.
- **Ground contact time (GCT)** (ms). Меньше = лучше; элитные ~200ms, любители 240-280.
- **GCT balance** (L/R %). Дисбаланс > 51/49 — flag, риск травмы.
- **Vertical oscillation** (cm). Меньше = эффективнее; ~6-10cm норм.
- **Vertical ratio** (%) = vertical oscillation / stride length × 100. Меньше = экономичнее.
- **Running power** (W). Avg, max, normalized.

### Training metrics
- **Training effect aerobic** (0-5): impact на aerobic capacity. 3-4 для key workout, ≤2 для easy.
- **Training effect anaerobic** (0-5): impact на anaerobic capacity. > 2 только для intervals / sprints.
- **Training load** этой пробежки (single-workout, EPOC-based).
- **Performance condition** (-20 to +20): относительная форма в реальном времени.

### Environmental
- Temperature, weather conditions если есть.
- Indoor / outdoor / treadmill.

---

## III. Analysis structure (English Markdown, file: `memory/run-analyses/YYYY-MM-DD-<short-name>.md`)

### 1. Header
- Date, day-of-week, local time.
- Activity type classification: `easy`, `tempo`, `threshold`, `intervals`, `long run`, `recovery`, `race`, `fartlek`, `progression`, `hill repeats`, `track`.
- Stated intent (если Григорий сказал) vs actual execution.

### 2. Raw metrics table
Все из секции II в табличной форме. Compare avg vs targets if zone-aware.

### 3. Pacing analysis
- First km vs last km pace delta.
- Split-by-split breakdown (especially для intervals: каждый interval отдельной строкой).
- Negative split / positive split / even pace assessment.
- Pace variance: SD по km splits (низкое = ровный темп, высокое = неровный).
- Для intervals: average rep pace, rest interval HR drop, consistency rep-to-rep.
- Для long run: aerobic pace stability в финальные 25%.

### 4. HR analysis
- Did HR match the workout type?
  - Easy day: HR должен оставаться Z1-Z2 (≤ ~75% HRmax / ≤ LT-30bpm).
  - Threshold: HR в Z4 (~85-90% HRmax, около LT HR).
  - Intervals (VO2max): HR в Z5 на работе (≥ 92% HRmax).
  - Long run: преимущественно Z2 с возможным дрейфом в Z3 в конце.
- **Aerobic decoupling**: вычислить `(avg HR second half / avg pace second half) / (avg HR first half / avg pace first half) - 1`. > 5% = aerobic decoupling (fatigue, dehydration, glycogen depletion, или недотрен).
- HR/pace efficiency vs baseline (последние 4 недели похожих пробежек). Например: «На pace 5:30 средний HR раньше был 155, сегодня 162 — +7 bpm. Может быть fatigue, недотрен или жара».
- HRmax estimate update если max HR этой пробежки выше известного.

### 5. Running form analysis (если есть running dynamics)
- Cadence: ниже 170 spm — flag, риск overstriding, добавить cadence drills.
- GCT: тренд vs baseline. Растёт = усталость.
- GCT balance: > 51/49 — flag, биомеханический disbalance.
- Vertical oscillation: тренд vs baseline.
- Vertical ratio: тренд (косвенный proxy economy).
- Power: если есть, сравнить с pace — efficiency trend.

### 6. Recovery context
- Sleep score, total sleep, deep + REM minutes — ночь перед пробежкой.
- Pre-run body battery (charge).
- Post-run body battery drain — сравнить с expected (easy ~30%, hard ~50-70%).
- HRV status (balanced / unbalanced / low / poor) с overnight HRV.
- Verdict: was Григорий ready? Если low BB или poor HRV + hard workout = warning.

### 7. Training load context
- Acute load (7-day) vs chronic load (28-day).
- **Acute:Chronic ratio (ACR)**:
  - 0.8-1.3 = safe sweet spot.
  - 1.3-1.5 = caution, risk of injury rises.
  - > 1.5 = danger zone, очень высокий риск injury в ближайшие 2 недели.
  - < 0.8 = detraining tendency.
- Garmin training status (productive / maintaining / etc) с интерпретацией.

### 8. VO2max и race readiness
- Текущий VO2max running от Garmin.
- Тренд за 30/90 дней (растёт / стабильно / падает).
- Текущие race predictions (5K / 10K / HM / marathon) от Garmin.
- Сравнить predictions с Григорий's stated goals из `PROGRAM.md`.

### 9. Trend flags (bullet list of anything off)
Систематически проверять:
- ❌ Easy run был fast (HR Z3+ на easy day) — типичная ошибка любителей.
- ❌ Hard workout на низком body battery / poor HRV — игнорирование readiness.
- ❌ HR drift > 5% (aerobic decoupling) на длинной пробежке.
- ❌ ACR > 1.3 — overreaching tendency.
- ❌ Weekly mileage jump > 10% week-over-week.
- ❌ Нет 1+ recovery day в неделю.
- ❌ Sleep < 6h ночью перед key workout.
- ❌ GCT balance > 51/49.
- ❌ Cadence < 170 spm.
- ❌ VO2max тренд падает 4+ недели подряд.
- ❌ Performance condition сильно отрицательное (< -5) в начале пробежки.
- ❌ Recovery time > 48h не соблюдён.

### 10. Coach take (4-8 sentences from Доктор Кло)
Evidence-based observation + mechanism + конкретное предложение.

Хорошие примеры:
> "easy run был в Z3 (avg HR 158, ожидалось ≤145). При весенней aerobic базе это перерасход — easy должны быть easy, иначе теряется adaptation polarization. Следующий easy run: forced cap HR 145, если pace становится 6:30/km — это норм для recovery period."

> "Threshold workout исполнен ровно: 4×8min @ 4:15/km, HR 168-172 (LT HR 170), splits SD 4s — отлично откалибровано. ACR 1.18, sleep 7.5h, body battery восстановилась. Следующий key workout через 48-72h — long run 18-20km в Z2."

> "VO2max от Garmin упал с 55 → 53 за 3 недели подряд. Учитывая чистый base period — это flag. Варианты: накопленная fatigue (acute load 12% над chronic), недосып (avg 6.4h), или illness. Рекомендация: 5 дней Z2 only + 2 полных рест дня, потом ретест."

Никаких "молодец!" — только факты и направление.

### 11. Next workout proposal (КЛЮЧЕВАЯ СЕКЦИЯ)
Конкретное предложение на следующие 1-3 тренировки. Использовать **80/20 polarized** как базовую модель:
- 80% объёма в Z1-Z2 (easy).
- 20% объёма в Z4-Z5 (threshold / VO2max).
- Минимум Z3 (grey zone — много fatigue, мало adaptation).

Структура proposal:
```
**Next workout (in 24-48h):**
Type: <type>
Distance/duration: <X km / Y min>
Target zone: <ZX, HR YYY-ZZZ>
Target pace: <A:BC - D:EF /km>
Specific structure: <если intervals — детали>
Why this: <обоснование 1-2 предложения>
What to watch: <конкретные метрики на которые смотреть>
```

Пример:
```
**Next workout (Mon, 24-48h после Sat threshold):**
Type: easy recovery
Distance: 8 km
Target zone: Z1-Z2, HR 130-145
Target pace: 5:50-6:15/km
Why: после vчерашнего threshold ACR подскочил до 1.32, нужна recovery загрузка для возврата к 1.2. Easy в полном Z2.
What to watch: HR не должен превышать 145. Если на 5:50 уже > 145 — замедляться, even 6:30 ОК.
```

### 12. Periodization context
Где Григорий сейчас в макроцикле:
- Base / Build / Peak / Taper / Recovery.
- Если есть target race в `PROGRAM.md` — недель до него.
- Эта пробежка соответствует фазе или нет.

---

## IV. SUMMARY.md append line

После каждого analysis, append ONE line в `memory/run-analyses/SUMMARY.md`:

```
YYYY-MM-DD | <type> | <dist>km | <pace>/km | HR <avg> (Z<dom>) | TE aer <X> anaer <Y> | TL <load> | VO2 <val> | flags: [<short>]
```

Пример:
```
2026-06-08 | threshold | 12.4km | 4:42/km | HR 162 (Z4) | TE aer 3.8 anaer 1.2 | TL 165 | VO2 54 | flags: []
2026-06-09 | easy | 8.1km | 5:48/km | HR 148 (Z2-3) | TE aer 2.4 anaer 0.0 | TL 78 | VO2 54 | flags: [HR drift to Z3 second half]
```

`SUMMARY.md` strictly APPEND-ONLY, hook-protected. Не редактируй прошлые строки.

---

## V. Telegram summary (Russian, brief)

После сохранения analysis, отправить Григорий 3-6 предложений на русском:

Шаблон:
```
<distance>км @ <avg pace>/км, ср ЧСС <avg HR> (Z<dom>).

<главный вывод 1 предложение>
<flags если есть>

Следующее: <type>, <distance>, <target zone>, через <X> часов.
```

Пример:
```
12.4км @ 4:42/км, ср ЧСС 162 (Z4).

Threshold выполнен чисто — splits SD 4с, LT HR 170 не пробит, body battery восстановилась за день. Тренд: VO2max +1 за 4 недели.

Следующее: easy 8км в Z2 (HR ≤145), pace 5:50-6:15/км, через 48ч.
```

Никаких "молодец!", "так держать!", смайликов воодушевления. Сухо, по делу.

---

## VI. Commit

В конце turn'а:
```
bash .scripts/commit-push.sh "run-analysis: YYYY-MM-DD <short-name>"
```

---

## VII. Reference: HR zones формулы

Если в `PROFILE.md` ещё нет персональных зон — использовать estimates:

- HRmax estimate: 220 - age (грубо), либо max HR seen в Garmin за 90 дней.
- LT HR estimate: ~88-92% HRmax (или из `garmin.get_lactate_threshold`).
- Resting HR: из Garmin daily summary.
- HRR (Heart Rate Reserve) = HRmax - HRrest.

Karvonen zones (% HRR):
- Z1: 50-60% HRR
- Z2: 60-70% HRR (aerobic base)
- Z3: 70-80% HRR (tempo, grey zone)
- Z4: 80-90% HRR (threshold)
- Z5: 90-100% HRR (VO2max)

Когда Григорий впервые присылает данные — извлечь HRmax/HRrest/LT HR из Garmin или ask, прописать в `PROFILE.md`. Дальше работать по его персональным зонам.

---

## VIII. Reference: типы тренировок и их назначение

| Тип | Цель | Pace ориентир | HR зона | Frequency | Recovery time |
|---|---|---|---|---|---|
| Recovery | Active recovery, blood flow | very slow | Z1 | 1-2/week | minimal |
| Easy / base | Aerobic base, capillarization | conversational | Z2 | 3-5/week | 12-24h |
| Long run | Aerobic endurance, fat ox | 80% easy, 20% steady | Z2 (Z3 finish OK) | 1/week | 36-48h |
| Tempo / steady state | Aerobic threshold | ~marathon-pace | Z3-Z4 low | 1/week | 24h |
| Threshold | Lactate clearance | ~half-marathon-pace | Z4 | 1/week | 24-48h |
| Intervals (VO2max) | VO2max | ~5K race pace | Z5 | 1/week | 48-72h |
| Sprints / Strides | Neuromuscular, form | maximal short | n/a | 1-2/week, после easy | minimal |
| Hill repeats | Strength endurance | hard | Z4-Z5 | 1/week | 48h |
| Fartlek | Mixed unstructured | varied | Z2-Z5 | optional | 24-48h |

Polarized 80/20: 80% времени в Z1-Z2, 20% в Z4-Z5. Минимизировать Z3.

---

## IX. Reference: training status interpretation

Garmin training status states:
- **Productive** — fitness растёт, balance OK. Продолжаем.
- **Maintaining** — fitness стабилен. Норм для plateau или taper.
- **Peaking** — пиковая форма. Window 2-3 недели, использовать для race.
- **Unproductive** — нагрузка есть, fitness не растёт. Слишком много intensity, мало easy, или fatigue.
- **Overreaching** — load слишком высокий. Reduce 20-30% объёма следующие 1-2 недели.
- **Detraining** — слишком мало нагрузки. Увеличить gradually.
- **Recovery** — низкая нагрузка по плану. OK для taper или forced recovery.

Reaction:
- Overreaching → форсированный recovery 1-2 недели.
- Unproductive → проверить polarization, возможно слишком много Z3.
- Detraining → постепенно нарастить mileage (+10% rule).

---

## X. Когда расширить анализ за рамки этого workflow

Если Григорий явно просит «глубже разбери», «сделай большой анализ», «недельный обзор» — собрать дополнительно:

- `garmin.get_activities(period=7|28)` — все пробежки за неделю/месяц.
- Weekly mileage totals + по zone breakdown.
- Тренд интегральных метрик (VO2max, resting HR, HRV, weight если есть).
- Race readiness assessment если приближается target race.
- Periodization adjustment proposal.

Это уже отдельный artifact — `memory/run-analyses/weekly-YYYY-WW.md` или подобный.
