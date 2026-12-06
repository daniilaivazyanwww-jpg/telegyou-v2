#!/bin/bash
# Telegyou: после переноса плиток «Все настройки» на главный экран тайл «Внешний вид»
# на главном экране открывал только урезанную веб-версию (аватар/снег/гирлянда/фон) —
# полная нативная страница (смена иконки приложения + «Значки непрочитанных»,
# «Имена в списке чатов», «Текст в списке чатов», «Фон чата», «Фон приложения»,
# «Сбросить все свои цвета») стала недостижима. Добавляем в урезанную версию
# переход на полную нативную страницу — так же, как в «Архиве» уже есть
# переход на «Открыть полный архив».
set -e
python3 - <<'PY'
P = "TMessagesProj/src/main/assets/telegyou/index.html"
h = open(P, encoding="utf-8").read()

MARK = "telegyou:lookescape"
if MARK in h:
    print("lookescape: уже готово")
    raise SystemExit(0)

OLD = '''        <div style="text-align:center;">
          <div class="mini-avatar" style="width:52px;height:52px;margin:0 auto 4px;">${renderAvatarSVG(state.avatar, 52)}</div>
          <span style="font-size:11px;font-weight:700;">Выбрана</span>
        </div>
      </div>

      <div class="avatar-grid">'''

if h.count(OLD) != 1:
    raise SystemExit("lookescape: место не найдено (шапка «Внешний вид»)")

NEW = '''        <div style="text-align:center;">
          <div class="mini-avatar" style="width:52px;height:52px;margin:0 auto 4px;">${renderAvatarSVG(state.avatar, 52)}</div>
          <span style="font-size:11px;font-weight:700;">Выбрана</span>
        </div>
      </div>

      <div class="card row-card" onclick="nativeOpen('colors')">
        <div class="icon-badge" style="margin:0;">🎨</div>
        <div><div class="tile-title">Иконка и свои цвета</div><p class="subtext">Сменить иконку, цвет непрочитанных, фон чата и ещё</p></div>
      </div>
      <!-- ''' + MARK + ''' -->

      <div class="avatar-grid">'''

h = h.replace(OLD, NEW, 1)
open(P, "w", encoding="utf-8").write(h)
print("lookescape: переход на полную страницу «Внешний вид» добавлен")
PY
echo "lookescape: готово"
