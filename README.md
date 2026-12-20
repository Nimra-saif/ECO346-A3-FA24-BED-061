# ECO346 Assignment 3 – Fall 2026
**Focus Country:** Estonia (EST) | **Section:** A

## Question 1: Joining Data to a World Map
- **1.1 Remaining countries in 2023:** 210
- **1.2 Map units with a value (out of 177):**
  - `ISO_A3`: 167
  - `ISO_A3_EH`: 169
  - `ADM0_A3`: 167
- **1.3 Anti-joins using `ISO_A3_EH`:**
  - Map units with no value (excluding Antarctica): 7 (Western Sahara, French Southern and Antarctic Lands, Lesotho, Ukraine, Northern Cyprus, Somaliland, Kosovo)
  - Data rows with no map unit: 41
  - **Explanation:** Using `ISO_A3` leaves out France and Norway because Natural Earth puts `-99` instead of their actual codes. Switching to `ISO_A3_EH` fixes this issue since it keeps `FRA` and `NOR`. As for the 41 data rows without a match, most of them are small countries or islands like Malta and Singapore that do not appear on the 1:110m map.
- **1.4 Focus Country (Estonia – EST):**
  - 2023 solar share: **12.5%**
  - Has a map unit after join: **Yes**

![Q1 Solar Share 2023](figures/q1_solar_map_2023.svg)

## Question 2: Projections Change What a Map Says
- **2.1 Continent Area Share (%)**

| Continent | Web Mercator (EPSG:3857) | Equal Earth (EPSG:8857) |
| :--- | :---: | :---: |
| Asia | 14.4% | 23.1% |
| Africa | 10.2% | 22.2% |
| North America | 34.6% | 18.1% |
| Europe | 31.1% | 17.1% |
| South America | 6.4% | 13.2% |
| Oceania | 3.3% | 6.3% |
| Seven seas (open ocean) | 0.0% | 0.0% |

- **2.3 Explanation:**
  When making a choropleth map, it is better to use an equal-area projection like Equal Earth (EPSG:8857) so land sizes stay accurate. Web Mercator (EPSG:3857) stretches regions closer to the poles—Europe goes from 17.1% up to 31.1%, while Africa shrinks from 22.2% down to just 10.2%. This makes Europe look way bigger and exaggerates its data compared to Africa. Equal Earth keeps the real proportions so the map does not mislead anyone.

![Q2 Projection Comparison](figures/q2_projection_comparison.svg)

## Question 3: Mapping Change (2013–2023)
- **3.1 Summary Statistics:**
  - Countries on the map with a change: **169**
  - Countries showing a fall (`< 0 pp`): **1**
  - Largest increase: **Palestine (40 percentage points)**
  - Focus country (Estonia – EST) change: **12.54 pp** (2013: 0% → 2023: 12.544%)
- **3.2 Palette Choice:** Diverging palette centered at 0 percentage points.
- **3.3 Explanation:**
  A diverging palette centered at zero works best here because the change goes in both directions (negative and positive). Out of 169 countries, 1 country saw a drop while the rest either stayed the same or increased (up to 40 pp in Palestine). Putting zero in the middle separates the negative value in red from the gains in blue. A normal sequential palette would have mixed that drop with the lowest positive values, making it hard to notice.

![Q3 Solar Change 2013-2023](figures/q3_solar_change_2013_2023.svg)

## Bonus: Dorling Cartogram (2023 Population)
This Dorling cartogram scales each country by its 2023 population instead of land area. It makes it easy to see that heavily populated countries like India and China hold a huge share of the world population compared to big but less populated countries like Canada, Russia, or Australia. Unlike the normal map in Question 1, this view shows where most people actually live and what solar share they have.

![Bonus Dorling Cartogram](figures/bonus_dorling_cartogram_2023.svg)
