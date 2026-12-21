# Специфікація пайплайну обробки фото zerocam

Dec 21, 2026 · @Vladyslav

## Мета, джерела і достовірність

Обробка фото в zerocam (`com.rodriguezrama.LutCam`, v7.1.3, iOS 18+) — це ланцюжок із 15 Core Image колір-кернелів у лінійному BT.2020, 3D-LUT у просторі Apple Log і фінального шару bloom/halation/зерна. Документ описує кожен кернел так, щоб інший агент міг відтворити його математику в дослідницьких цілях.

**Джерела.** Основний виконуваний файл `Zerocam` зашифрований FairPlay (`cryptid=1`, діапазон 0x4000–0x53C000), тому Swift-код недоступний. Відкритими лишилися:

- `ZerocamKernels.ci.metallib` (16 491 байт) — повернуто до LLVM IR (AIR, `air64_v27-apple-ios18.0.0`) через llvmlite (LLVM 22.1). Шлях вихідника в метаданих: `Zerocam/Shared/ZerocamKernels.ci.metal`.
- Шість файлів `.cube` (33³) із заголовками, що описують вхід і вихід LUT.
- Таблиця імпортів (3 151 символ) і рядки локалізації `Localizable.strings`.
- Розширення `ZerocamCameraExtension` містить побайтово ідентичний `ZerocamKernels.ci.metallib`, тобто фото з Lock Screen обробляються тим самим кодом.

**Рівні достовірності.** Кожне твердження нижче позначене одним із трьох тегів:

- **\[IR\]** — прочитано безпосередньо з LLVM IR кернела; константи переведено з hex у десяткові скриптом.
- **\[імпорт\]** — випливає з імпортованого символу або заголовка файлу.
- **\[висновок\]** — логічна реконструкція (порядок стадій, вбудовані фільтри). Перевіряється лише розшифрованим бінарником або хуком Frida.

Математика окремих кернелів відтворюється точно. Порядок стадій і значення параметрів за замовчуванням є висновком.

**Застереження.** LUT-файли й назви «Zerolook» належать авторам застосунку. Для відтворення генеруйте власні LUT за тим самим контрактом входу/виходу (розділ Стадія 3), а не копіюйте їхні.

## Огляд пайплайну

Пайплайн такий: вхід → лінійний BT.2020 → тон сцени → Apple Log → LUT → назад у лінійний → сяйво і зерно → вихідні коди. Назви та сигнатури кернелів — \[IR\]. Порядок — \[висновок\]: його зібрано за тим, у якому просторі кожен кернел приймає і віддає дані.

*Diagram: Превʼю і фото проходять один ланцюжок кернелів у лінійному BT.2020 (пайплайн обробки · 10 стадій, гілка bloom)*

Усі кернели — поточкові `CIColorKernel`, без сусідніх пікселів. Усе, що потребує сусідів (LUT, розмиття), роблять вбудовані фільтри Core Image. `liveScene` стосується передусім превʼю; `zeroLogV1`, `appleLogTIFF` і `appleLogToLinear` у головний ланцюжок не входять.

## Колірні простори й конвенції

Усі обчислення йдуть у **лінійному BT.2020 (D65) з плаваючою комою** \[імпорт: `kCGColorSpaceExtendedLinearITUR_2020`, `kCIContextWorkingColorSpace`, `kCIContextWorkingFormat`, `kCIFormatRGBAh`\]. Значення можуть виходити за \[0, 1\] — простір «extended».

**Спільна обгортка кожного кернела** \[IR\]. Майже кожен кернел робить `unpremultiply` на вході, працює з `rgb` і повертає `premultiply(float4(rgb', a))`, тобто альфа не змінюється. Винятки: `blend` (працює з premultiplied float4) і `highlights` та `ring` (повертають alpha = 1).

**Яскравість** \[IR\]. Скрізь, де потрібна яскравість, використано коефіцієнти BT.2020:

```latex
Y = 0.2627\,R + 0.678\,G + 0.0593\,B
```

**Матриці** \[IR, перевірено обчисленням оберненої\]:

| Назва | Рядки матриці (множать вектор-стовпець RGB) | Де використано |
| --- | --- | --- |
| M₇₀₉→₂₀₂₀ | (0.6274039, 0.329283, 0.04331307); (0.06909729, 0.9195404, 0.01136232); (0.01639144, 0.08801331, 0.8955953) | `decodeCodes`, `displayToWorking` |
| M₂₀₂₀→₇₀₉ | (1.6605, −0.5876, −0.0728); (−0.1246, 1.1329, −0.0084); (−0.0182, −0.1006, 1.1187) | `srgbCodes`, `linearSRGBCodes` |
| M\_wide (не ідентифікована) | (0.9750429, −0.07685649, 0.1018136); (0.000844545, 0.8615375, 0.1376179); (0.01987816, 0.04924258, 0.9308792) | `appleLogCodes` при `wide > 0.5` |
| M\_log4 (не ідентифікована) | (1.130302, −0.02039285, −0.1099093); (−0.02554706, 1.310849, −0.2853023); (−0.09259861, −0.164653, 1.257252) | `decodeCodes` при `transfer = 4` |

Обернена до M₇₀₉→₂₀₂₀ збігається з M₂₀₂₀→₇₀₉ до четвертого знака. Сума кожного рядка M\_wide і M\_log4 дорівнює 1.0, тобто обидві зберігають білу точку.

**Fast math** \[IR\]. Кернели скомпільовано з `fast_math_enable` і `denorms_disable`, тому `pow`, `log2`, `exp2` — наближені версії. Для бітової точності на CPU використовуйте звичайні float32-функції і допуск порядку 1e-4.

## Стадія 1: декодування входу

Стадія переводить будь-який вхід у лінійний BT.2020. Для цього є два кернели.

### `decodeCodes(p, transfer)` \[IR\]

Спочатку `x = max(rgb, 0)`. Далі параметр `transfer` (float, порівнюється з порогами 0.5 / 1.5 / 2.5 / 3.5) обирає передатну функцію:

| transfer | Крива (код → лінійне) | Формула | Матриця після |
| --- | --- | --- | --- |
| 0 | sRGB EOTF | x ≤ 0.04045: x/12.92; інакше ((x+0.055)/1.055)^2.4 | M₇₀₉→₂₀₂₀ |
| 1 | Обернена BT.709 OETF | x < 0.081: x/4.5; інакше ((x+0.099)/1.099)^(1/0.45) | M₇₀₉→₂₀₂₀ |
| 2 | Чиста гама 2.4 | x^2.4 | M₇₀₉→₂₀₂₀ |
| 3 | Лінійний | x | M₇₀₉→₂₀₂₀ |
| 4 | Невідома лог-крива | x ≤ 0.02740668: x·0.09574629; інакше 2^(13.64396·x − 7) − 0.0075 | M\_log4 |

Константи IR: 0.9478673 = 1/1.055, 0.9099181 = 1/1.099, 2.222222 = 1/0.45, 0.2222222 = 1/4.5, 0.07739938 = 1/12.92.

Крива 4 \[висновок\]: діапазон 2^−7…2^6.64 дає приблизно 13.6 стопа. Ймовірно, це сумісність зі «старим Log-профілем» для імпортованих LUT. На це вказує рядок локалізації «This LUT was made for an old Log profile».

```metal
float4 decodeCodes(float4 p, float transfer) {
  float4 u = unpremultiply(p);
  float3 x = max(u.rgb, 0);
  if (transfer > 3.5) { // log-4
    float3 lin = select(x * 0.09574629, exp2(x * 13.64396 - 7) - 0.0075, x > 0.02740668);
    return premultiply(float4(M_log4 * lin, u.a));
  }
  if      (transfer < 0.5) x = select(x / 12.92, pow((x + 0.055) / 1.055, 2.4), x > 0.04045);
  else if (transfer < 1.5) x = select(x / 4.5,   pow((x + 0.099) / 1.099, 1/0.45), x >= 0.081);
  else if (transfer < 2.5) x = pow(x, 2.4);
  return premultiply(float4(M709to2020 * x, u.a));
}
```

### `displayToWorking(pixel)` \[IR\]

Це спеціалізація `decodeCodes` для `transfer = 0` (sRGB EOTF + M₇₀₉→₂₀₂₀), але без `max(·, 0)` перед кривою: max береться лише всередині гілки зі степенем.

&#91;Висновок\] Він потрібен для входів, що вже display-referred: імпортованих JPEG/HEIC, мініатюр, елементів UI, які треба покласти в робочий простір.

## Стадія 2: тон сцени

Три кернели змінюють експозицію, контраст і «хром» ще в лінійному сцено-орієнтованому світлі, до Log і LUT.

### `liveScene(p, exposure, gamma, shoulder)` \[IR\]

```latex
x = \max(\mathrm{rgb}, 0),\quad c = \min(x, 0.97)
```

```latex
s = \max\left(1 - 0.95\,c^{4},\; 0.05\right)^{-\mathrm{shoulder}}
```

```latex
\mathrm{out} = x^{\gamma}\cdot s \cdot 2^{\mathrm{exposure}}
```

- `exposure` — у стопах (EV).
- `gamma` — степінь, що нахиляє середні тони; 1.0 нічого не змінює.
- `shoulder` ≥ 0 підсилює значення біля 1.0. Множник s росте від 1 при x = 0 до ≈ 6.3^shoulder при x = 0.97; обрізання c ≤ 0.97 і основа ≥ 0.05 уникають ділення на нуль.

&#91;Висновок\] Назва і форма вказують, що це **розгортання «плеча» відеокадру назад у сцену**. Кадри з `AVCaptureVideoDataOutput` уже тоново стиснуті ISP і мають display-referred вигляд. Кернел приблизно відновлює сцено-лінійні світла, щоб превʼю пройшло той самий Log+LUT, що й повнорозмірне фото з RAW. Для RAW-гілки ймовірні значення `gamma = 1`, `shoulder = 0`.

### `zeroLift(p, k)` \[IR\]

```latex
y = \frac{k\,x}{(k-1)\,x + 1},\qquad x = \max(\mathrm{rgb}, 0)
```

Раціональна крива, що проходить через (0, 0) і (1, 1). При k > 1 піднімає тіні й середні тони, при k < 1 опускає. Застосовується до кожного каналу окремо; при x > 1 значення стискаються до межі k/(k−1).

### `recipeTone(p, highlights, shadows, chrome)` \[IR\]

Кернел має два кроки. Обидва беруть маски від яскравості **вхідного** пікселя Y₀ = max(Y(rgb), 0), а не від уже зміненого.

Позначення: S(a, b, t) = smoothstep, тобто u = clamp((t − a)/(b − a), 0, 1), S = u²(3 − 2u).

**Крок 1, світла й тіні (експозиційна маска):**

```latex
m_h = S(0.18,\,0.85,\,Y_0),\qquad m_s = 1 - S(0.02,\,0.30,\,Y_0)
```

```latex
\mathrm{ev} = 0.65\,h\,m_h \;-\; 0.85\,s\,m_s,\qquad \mathrm{rgb}_1 = \mathrm{rgb}\cdot 2^{\mathrm{ev}}
```

Додатні `highlights` освітлюють світла. Додатні `shadows` **поглиблюють** тіні (знак мінус).

&#91;Висновок\] Повзунок «Contrast» в UI описано як S-криву: «додатні значення освітлюють світла й поглиблюють тіні». Це відповідає `highlights = shadows = contrast`. «Custom highlights and shadows» задає їх окремо.

**Крок 2, chrome (затемнення насичених кольорів):**

```latex
\mathrm{sat} = \frac{\max(\mathrm{rgb}_1) - \min(\mathrm{rgb}_1)}{\max(\max(\mathrm{rgb}_1),\;10^{-4})}
```

```latex
m_c = S(0.12,\,0.65,\,\mathrm{sat})\cdot\left(1 - S(0.6,\,1.2,\,Y_0)\right)
```

```latex
\mathrm{rgb}_2 = \mathrm{rgb}_1\cdot 2^{-0.45\,\mathrm{chrome}\,m_c}
```

Насиченість — HSV-подібна (max−min)/max. Ефект слабне в дуже яскравих ділянках. При chrome = 1 найнасиченіші кольори темнішають до 0.45 стопа. За результатом це нагадує Color Chrome Effect у камерах Fujifilm \[висновок про аналог\].

```metal
float4 recipeTone(float4 p, float h, float s, float chrome) {
  float4 u = unpremultiply(p); float3 c = u.rgb;
  float Y0 = max(dot(c, float3(0.2627, 0.678, 0.0593)), 0);
  float ev = 0.65*h*smoothstep(0.18, 0.85, Y0) - 0.85*s*(1 - smoothstep(0.02, 0.30, Y0));
  float3 c1 = c * exp2(ev);
  float mx = max3(c1), mn = min3(c1);
  float sat = (mx - mn) / max(mx, 1e-4);
  float mc = smoothstep(0.12, 0.65, sat) * (1 - smoothstep(0.6, 1.2, Y0));
  return premultiply(float4(c1 * exp2(-0.45*chrome*mc), u.a));
}
```

## Стадія 3: Log-кодування і LUT

Перед LUT зображення кодується в **Apple Log**, бо всі LUT очікують саме такий вхід. Після LUT результат повертається в лінійний робочий простір.

### Контракт LUT \[імпорт: заголовки .cube\]

| Файл | Розмір | Походження (з TITLE/коментаря) | Вхід → вихід |
| --- | --- | --- | --- |
| zero.cube | 33³ | `scripts/generate-film-looks.swift` | Apple Log, BT.2020, D65 → sRGB primaries + sRGB transfer, display-referred |
| subtile.cube | 33³ | `scripts/generate-film-looks.swift` | те саме |
| zerocrome.cube | 33³ | `scripts/generate-film-looks.swift` | те саме |
| zerolog.cube | 33³ | `scripts/generate-film-looks.swift` | те саме |
| zerofilm.cube | 33³ | «Generated by Resolve» | не вказано; ймовірно те саме \[висновок\] |
| zerosoft.cube | 33³ | «Generated by Resolve» | не вказано; ймовірно те саме \[висновок\] |

У кожному файлі 35 937 рядків даних. Чотири LUT згенеровано скриптом «лише з власних параметрів», тобто аналітично, а не підгонкою під чужі LUT.

### `appleLogCodes(p, wide)` \[IR\]

Кодує лінійний BT.2020 у коди Apple Log. При `wide > 0.5` спершу множить на M\_wide. Що це за гамут, не встановлено. Константи збігаються з публічною специфікацією Apple Log:

| Константа | Значення в IR |
| --- | --- |
| R₀ | −0.05641088 |
| Rₜ | 0.01 |
| c | 47.28711 |
| β | 0.00964052 |
| γ | 0.08550479 |
| δ | 0.6933695 |

```latex
P(x) = \begin{cases} c\,\max(x - R_0,\,0)^2, & x < R_t \\ \gamma\,\log_2\!\big(\max(x + \beta,\,10^{-6})\big) + \delta, & x \ge R_t \end{cases}\qquad P \leftarrow \mathrm{clamp}(P, 0, 1)
```

### `appleLogTIFF(pixel)` \[IR\]

Та сама крива Apple Log без M\_wide. Назва вказує на запис Log-TIFF \[висновок\]; у застосунку є `kCGImagePropertyTIFF*`, але сам виклик не підтверджено.

### `appleLogToLinear(p)` \[IR\]

Обернена крива. Pₜ = c·(Rₜ − R₀)² ≈ 0.2085.

```latex
x(P) = \begin{cases} \sqrt{P / c} + R_0, & P < P_t \\ 2^{(P - \delta)/\gamma} - \beta, & P \ge P_t \end{cases},\qquad P = \mathrm{clamp}(\mathrm{code}, 0, 1)
```

### `zeroLogV1(pixel)` \[IR\]

Власна лог-крива застосунку, симетрична відносно нуля:

```latex
y = \mathrm{clamp}\!\left(\frac{\mathrm{sign}(x)\,\log_2(1 + 100\,|x|) + 2}{14},\;0,\;1\right)
```

y = 0 при x ≈ −0.03, y = 1 при x ≈ 40.95. \[Висновок\] Це попередній формат Log для LUT («v1»). Поточні LUT подаються в Apple Log, тож для відтворення сучасного пайплайну ця крива не обовʼязкова.

### Застосування LUT \[висновок\]

У бібліотеці немає жодного кернела з семплером, лише колірні. Отже, LUT застосовується вбудованим фільтром Core Image, найімовірніше `CIColorCubeWithColorSpace` або `CIColorCube` з трилінійною інтерполяцією.

Вихід LUT — display-referred sRGB. Щоб повернутися в лінійний BT.2020, логічно застосувати `displayToWorking`: це точно sRGB EOTF + M₇₀₉→₂₀₂₀.

### `blend(a, b, amount)` \[IR\]

```latex
\mathrm{out} = \mathrm{mix}(a,\,b,\,\mathrm{amount}) = a + (b - a)\cdot \mathrm{amount}
```

Змішування premultiplied float4, разом з альфою. \[Висновок\] a — зображення до «лука», b — після LUT, обидва в лінійному BT.2020. `amount` задає силу Zerolook.

## Стадія 4: bloom, halation і зерно

Останній шар імітує плівку: м'яке сяйво світел (bloom), червоно-помаранчевий ореол навколо них (halation) і зерно, що залежить від яскравості. Розмиття робиться не в цій бібліотеці, тобто вбудованим фільтром \[висновок: `CIGaussianBlur`, радіуси невідомі\].

### `highlights(p, threshold)` \[IR\]

Виділяє світла для bloom:

```latex
m = S(t,\; t + 0.2,\; Y),\qquad \mathrm{out} = (m\cdot\mathrm{rgb},\; 1)
```

Y рахується від unpremultiplied rgb без обрізання знизу. Вихід має alpha = 1 і не премультиплікується.

### `ring(blurred, original)` \[IR\]

```latex
\mathrm{out} = \big(\max(\mathrm{blurred.rgb} - \mathrm{original.rgb},\; 0),\; 1\big)
```

&#91;Висновок\] Віднімання лишає тільки ту частину розмитого світла, що вийшла **за межі** джерела. Так halation з'являється ореолом навколо яскравого обʼєкта, а не на ньому. Ймовірна схема: `original` = маска світел, `blurred` = її розмиття з більшим радіусом.

### `finish(p, glow, halo, glowAmount, haloAmount, grainAmount, grainSize, d)` \[IR\]

**Склад сяйва:**

```latex
\mathrm{rgb}' = \mathrm{rgb} + g_a\cdot\mathrm{glow.rgb} + h_a\cdot\mathrm{halo.rgb}\odot(1,\;0.16,\;0.025)
```

Halo тонується майже чисто червоним кольором (G у 6 разів, B у 40 разів слабші за R). Glow додається нейтрально.

**Зерно** — монохромне, однакове для всіх трьох каналів:

```latex
q = \lfloor d / \mathrm{grainSize} \rfloor,\qquad n = \mathrm{fract}\big(\sin(q\cdot(12.9898,\;78.233))\cdot 43758.55\big) - 0.5
```

```latex
Y_f = \mathrm{clamp}(\max(Y(\mathrm{rgb}'), 0),\;0,\;1),\qquad \mathrm{rgb}'' = \mathrm{rgb}' + 0.15\cdot\mathrm{grainAmount}\cdot n\cdot\sqrt{Y_f + 0.02}
```

- `d` — координата пікселя призначення (`coreimage::destination`, у IR `d.coerce` типу float2). Зерно квантоване блоками `grainSize × grainSize` пікселів.
- Амплітуда росте як корінь з яскравості — модель схожа на дробовий шум Пуассона. Зерно видніше в середніх тонах і світлах, ніж у глибоких тінях.
- Шум детермінований (класичний GLSL-хеш), тобто один і той самий для однакових координат. Анімація зерна між кадрами превʼю з самого кернела не випливає.

**Важливо для відтворення** \[висновок\]: зерно задане в **пікселях виходу**. Без масштабування `grainSize` під роздільність превʼю та фото 12/48 Мп матимуть різне на вигляд зерно. Чи масштабує застосунок `grainSize`, з IR не видно.

```metal
float4 finish(float4 p, float4 glow, float4 halo, float ga, float ha,
              float grain, float gsize, destination d) {
  float4 u = unpremultiply(p);
  float3 c = u.rgb + ga*glow.rgb + ha*halo.rgb*float3(1, 0.16, 0.025);
  float n = fract(sin(dot(floor(d.coord()/gsize), float2(12.9898, 78.233))) * 43758.55) - 0.5;
  float Y = clamp(max(dot(c, float3(0.2627, 0.678, 0.0593)), 0), 0, 1);
  c += 0.15*grain*n*sqrt(Y + 0.02);
  return premultiply(float4(c, u.a));
}
```

## Стадія 5: вихідне кодування

Два кернели переводять робочий лінійний BT.2020 у коди для дисплея або файлу. Суфікс «Codes» означає, що результат пишеться без подальшого колір-менеджменту \[висновок: призначення з `colorSpace = nil`\].

### `srgbCodes(p)` \[IR\]

```latex
l = \max(M_{2020\to709}\,\mathrm{rgb},\;0),\qquad v = \begin{cases} 12.92\,l, & l \le 0.0031308 \\ 1.055\,l^{1/2.4} - 0.055, & l > 0.0031308 \end{cases}
```

Результат — стандартні sRGB-коди. Зверху вони не обрізаються: значення > 1 допустимі до запису в 8-бітний формат.

### `linearSRGBCodes(p)` \[IR\]

```latex
\mathrm{out} = M_{2020\to709}\,\mathrm{rgb}
```

Лише матриця, без кривої і без обрізання. Відʼємні та > 1 значення зберігаються, тобто це extended linear sRGB.

&#91;Висновок\] Імовірне призначення:

- `srgbCodes` — 8-бітні виходи: JPEG, мініатюри, картка рецепта з QR-кодом.
- `linearSRGBCodes` — float16-текстура `CAMetalLayer` у просторі extended linear sRGB, яка дозволяє EDR-превʼю.

Підтвердити це можна лише з налаштувань `CAMetalLayer` (`pixelFormat`, `colorspace`, `wantsExtendedDynamicRangeContent`) у розшифрованому коді.

HEIC-вихід (`AVVideoCodecTypeHEVC`) і теги кольору (`kCGImagePropertyExifColorSpace`) є в імпортах. У якому просторі (sRGB чи Display P3) пишуться файли, не встановлено. Проте LUT видають sRGB-первинні, тож sRGB — найімовірніший варіант.

## Превʼю в реальному часі, знімок і RAW

Превʼю і готове фото йдуть через одні й ті самі кернели, різниться лише джерело даних. UI обіцяє саме це: «Make your own look … and see it in the viewfinder before you shoot».

### Гілка превʼю (кожен відеокадр)

1. `AVCaptureSession` з `AVCaptureSessionPresetPhoto`. Камери обираються через `AVCaptureDeviceDiscoverySession` (WideAngle, UltraWide, Telephoto, Dual, Triple) \[імпорт\].
2. `AVCaptureVideoDataOutput` → `CMSampleBufferGetImageBuffer` → `CVPixelBuffer` → `CIImage` \[імпорт\].
3. Ланцюжок кернелів із `liveScene`, щоб відновити світла стиснутого відеокадру \[висновок\].
4. `CIContext` на `MTLCreateSystemDefaultDevice()` із робочим простором extended linear BT.2020, форматом `RGBAh` і ключем `kCIContextCacheIntermediates` \[імпорт; значення ключа невідоме\].
5. `CIRenderDestination` у текстуру drawable від `CAMetalLayer`. MTKView не використовується (класу немає в імпортах). Шар обгорнутий у SwiftUI через `UIViewRepresentable`.
6. Поворот кадру відстежує `AVCaptureDeviceRotationCoordinator`. `AVCaptureVideoPreviewLayer` теж імпортований — ймовірно, для режиму ZERO або до першого кадру \[висновок\].

### Гілка знімка

1. `AVCapturePhotoOutput` + `AVCapturePhotoSettings`. Кодек HEVC (HEIC), або JPEG коли HEIC вимкнено \[імпорт + рядок «Saves JPEG when off»\].
2. RAW-режими з UI: «RAW», «RAW (48 MP)», «Bayer RAW» («PRORAW or BAYER»). Рецепти та ZERO «проявляються з RAW».
3. RAW → `CIRAWFilter` → лінійний сигнал → той самий ланцюжок кернелів \[імпорт + висновок\]. Рядок «Zerolooks need a RAW photo» показує, що повна якість лука передбачає RAW-вхід.
4. Метадані через `CGImageDestination`: EXIF (експозиція, f-число, ISO, обʼєктив, час), GPS, TIFF Software, а також DNG DefaultCrop для кадрування RAW \[імпорт\].
5. Збереження: `PHAssetCreationRequest` із `PHAdjustmentData` та `PHContentEditingOutput` \[імпорт\]. \[Висновок\] Рецепт зберігається як adjustment data, тому фото з RAW можна перепроявити пізніше тими самими повзунками («A RAW photo can be edited later with the same dials»).

`AVCaptureBracketedStillImageSettings` і `AVCaptureManualExposureBracketedStillImageSettings` теж імпортовані, але для чого вони — невідомо.

### Камера з Lock Screen

Розширення `ZerocamCameraExtension` (`LockedCameraCapture`) зберігає знімок одразу. Обробку завершує основний застосунок при наступному відкритті («zerocam finishes it the next time you open the app»). Тобто це **відкладена обробка**: сирі дані чекають у спільній папці app group (`group.com.rodriguezrama.LutCam`) \[ентайтлмент + висновок\].

## Параметри рецепта і що лишилося невідомим

Рецепт складається із Zerolook (LUT) та кількох повзунків. У таблиці кожен повзунок UI зіставлено з параметром кернела. Зв'язок — висновок за назвами; діапазони та значення за замовчуванням невідомі.

| Повзунок в UI (рядок локалізації) | Параметр кернела | Підстава |
| --- | --- | --- |
| Zerolook | файл `.cube`; `blend.amount` — сила | назви файлів + кернел `blend` |
| Exposure / EV | `liveScene.exposure` (стопи) | тип формули 2^EV |
| Contrast (S-curve) | `recipeTone.highlights = shadows` | опис у рядку локалізації |
| Custom highlights and shadows | `recipeTone.highlights`, `recipeTone.shadows` окремо | назва |
| Bloom | `highlights.threshold`, `finish.glowAmount` | назва |
| Halation | `finish.haloAmount` (+ радіус розмиття) | назва |
| Grain | `finish.grainAmount`, `finish.grainSize` | назва |
| White balance (temperature, tint) | немає власного кернела | ймовірно `CIRAWFilter.neutralTemperature/neutralTint` або `CITemperatureAndTint` |
| — (у UI не знайдено) | `recipeTone.chrome`, `zeroLift.k`, `liveScene.gamma`, `liveScene.shoulder` | ймовірно зашиті в пресети Zerolook або калібровку |

**Відкриті питання** (закриваються лише розшифрованим бінарником або хуком Frida на `-[CIColorKernel applyWithExtent:arguments:]` та `-[CIContext startTaskToRender:…]`):

- Точний порядок виклику кернелів і чи пропускаються деякі з них у режимі ZERO.
- Значення параметрів для кожного Zerolook і діапазони повзунків.
- Радіуси розмиття для glow і halo, та чи вони масштабуються за роздільністю.
- Як визначено `M_wide` і криву `transfer = 4`.
- Як зроблено зебри та фокус-пікінг: для них немає кернелів у жодній з двох metallib.
- Режим `ZERO` — «оригінальний zerocam» без рецептів: який лук він застосовує (ймовірно `zero.cube`).

## Завдання для агента-реалізатора

Мета — дослідницька реімплементація пайплайну: еталон на Python/NumPy і порт на iOS (Core Image + Metal). Ресурси zerocam (LUT, назви луків, графіка) не копіюються.

### План

1. **Колірні утиліти** (Python, float32): матриці M₇₀₉→₂₀₂₀ та M₂₀₂₀→₇₀₉, sRGB EOTF/OETF, BT.709, гама 2.4, Apple Log пряма та обернена, zeroLogV1, smoothstep, яскравість BT.2020. Константи — з розділів вище.
2. **15 кернелів 1:1** як чисті функції над масивом H×W×4 (premultiplied RGBA). Обгортка unpremultiply → rgb-операція → premultiply, з винятками для `blend`, `highlights` і `ring`.
3. **Власні LUT** 33³ у форматі `.cube` за тим самим контрактом: вхід Apple Log / BT.2020 / D65, вихід sRGB display-referred. Перший — «нейтральний»: Apple Log → лінійне → M₂₀₂₀→₇₀₉ → простий тон-мепінг → sRGB OETF. Застосування — трилінійна інтерполяція, порядок даних як у `.cube` (R змінюється найшвидше).
4. **Збірка графа** в порядку з «Огляду пайплайну». Розмиття — гаусове, радіуси винесено в параметри.
5. **Вхід RAW** на десктопі через rawpy/LibRaw (лінійний вихід, без гами, у BT.2020 або з перетворенням). На iOS — `CIRAWFilter`.
6. **iOS-порт**: ті самі формули як `CIColorKernel` у `.ci.metal` (прапорець `-fcikernel`, лінкування `-cikernel`). Превʼю — `AVCaptureVideoDataOutput` → `CIImage` → граф → `CIRenderDestination` у `CAMetalLayer`. `CIContext` з робочим простором `extendedLinearITUR_2020` і форматом `RGBAh`.
7. **Відкриті параметри** (діапазони, радіуси, порядок у ZERO) — у конфігурації, з позначкою «припущення».

### Тести прийняття

- [ ] `appleLogToLinear(appleLogCodes(x)) ≈ x` для x ∈ \[0, 10\], похибка < 1e-4 (поза кліпом коду 1.0).
- [ ] M₇₀₉→₂₀₂₀ · M₂₀₂₀→₇₀₉ ≈ I з точністю до 1e-3.
- [ ] `decodeCodes(srgbCodes(x), 0) ≈ x` для x у гамуті BT.709.
- [ ] `zeroLift`: y(0) = 0, y(1) = 1 для будь-якого k > 0; k = 1 — тотожність.
- [ ] `recipeTone` з h = s = chrome = 0 — тотожність; `liveScene` з exposure = 0, gamma = 1, shoulder = 0 — тотожність.
- [ ] `finish` з усіма amount = 0 — тотожність; середнє зерна на 512×512 сірому полі ≈ 0 (|μ| < 1e-3).
- [ ] `blend(a, b, 0) = a`, `blend(a, b, 1) = b`.
- [ ] Нейтральний LUT + повний граф з нульовими параметрами дає той самий результат, що й пряме перетворення без LUT (ΔE₀₀ < 1 на ColorChecker-зображенні).
- [ ] Python і iOS дають однаковий результат на тому самому вході (різниця < 2/255 у 8-біт sRGB).

### Межі

- Тільки дослідницьке використання. Без копіювання `.cube`-файлів, назв «Zerolook» і брендингу.
- Усе, що в цьому документі позначено \[висновок\], реалізовувати як налаштування, а не як факт.
