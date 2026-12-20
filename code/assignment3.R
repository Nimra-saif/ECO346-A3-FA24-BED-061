library(sf)
library(tidyverse)

base_url <- "https://raw.githubusercontent.com/rafi-amiruddin/DVTE/main/data/"

world <- st_read(paste0(base_url, "geo/world_ne110.gpkg"))
solar <- read_csv(paste0(base_url, "external/owid_energy_solar.csv"))
countries <- read_csv(paste0(base_url, "countries.csv"))

k <- ((61 - 1) %% 217) + 1
my_country <- countries[k, ]
print(my_country)

# ==========================================
# QUESTION 1: Joining data to a world map
# ==========================================

solar_2023 <- solar %>%
  filter(year == 2023,
         !is.na(solar_share_elec),
         !is.na(iso_code),
         iso_code != "",
         !str_starts(iso_code, "OWID_"))

cat("\nQ1.1 - Remaining countries in 2023:", nrow(solar_2023), "\n")

adm_col <- if ("ADM0_A3" %in% names(world)) "ADM0_A3" else "ADMO_A3"

join_iso <- world %>% left_join(solar_2023, by = c("ISO_A3" = "iso_code"))
join_eh  <- world %>% left_join(solar_2023, by = c("ISO_A3_EH" = "iso_code"))
join_adm <- world %>% left_join(solar_2023, by = setNames("iso_code", adm_col))

cat("\nQ1.2 - Map units with a value (out of 177):\n")
cat("  ISO_A3   :", sum(!is.na(join_iso$solar_share_elec)), "\n")
cat("  ISO_A3_EH:", sum(!is.na(join_eh$solar_share_elec)), "\n")
cat(" ", adm_col, ":", sum(!is.na(join_adm$solar_share_elec)), "\n")

best_map <- join_eh
best_key <- "ISO_A3_EH"

map_no_val <- world %>%
  filter(ADMIN != "Antarctica") %>%
  anti_join(solar_2023, by = setNames("iso_code", best_key))
cat("\nQ1.3 - Map units with NO value (excluding Antarctica):", nrow(map_no_val), "\n")
print(map_no_val$ADMIN)

data_no_map <- solar_2023 %>%
  anti_join(st_drop_geometry(world), by = setNames(best_key, "iso_code"))
cat("\nQ1.3 - Data rows with NO map unit:", nrow(data_no_map), "\n")

estonia_val <- solar_2023 %>% filter(iso_code == "EST")
estonia_on_map <- best_map %>% filter(.data[[best_key]] == "EST")
cat("\nQ1.4 - Focus country (Estonia) 2023 value:\n")
print(estonia_val %>% select(country, iso_code, year, solar_share_elec))
cat("Is Estonia on the map?", nrow(estonia_on_map) > 0, "\n")

library(svglite)

if (!dir.exists("outputs")) dir.create("outputs")

world_ee <- best_map %>%
  filter(ADMIN != "Antarctica") %>%
  st_transform(crs = "+proj=eqearth")

estonia_ee <- world_ee %>% filter(ISO_A3_EH == "EST")

q1_map <- ggplot() +
  geom_sf(data = world_ee, aes(fill = solar_share_elec), color = "white", linewidth = 0.15) +
  geom_sf(data = estonia_ee, fill = NA, color = "red", linewidth = 0.6) +
  scale_fill_viridis_c(
    option = "plasma",
    na.value = "grey85",
    name = "Solar Share (%)"
  ) +
  labs(
    title = "Solar Share of Electricity Generation (2023)",
    subtitle = "Equal Earth projection | Focus country: Estonia (EST, 12.5%) highlighted in red",
    caption = "Source: Our World in Data & Natural Earth (1:110m) | Key: ISO_A3_EH"
  ) +
  theme_minimal(base_size = 11) +
  theme(
    legend.position = "bottom",
    axis.text = element_blank(),
    panel.grid = element_line(color = "grey90", linewidth = 0.2)
  )

print(q1_map)

ggsave("outputs/q1_solar_map_2023.svg", plot = q1_map, width = 10, height = 6)
cat("\nMap saved to: outputs/q1_solar_map_2023.svg\n")

# ==========================================
# QUESTION 2: Projections change what a map says
# ==========================================
library(patchwork)

sf_use_s2(FALSE)

world_no_ant <- best_map %>%
  filter(ADMIN != "Antarctica") %>%
  st_make_valid()

world_ee_8857 <- world_no_ant %>%
  st_transform(crs = 8857) %>%
  mutate(area_ee = as.numeric(st_area(.)))

world_wm_3857 <- world_no_ant %>%
  st_crop(xmin = -180, xmax = 180, ymin = -60, ymax = 83.6) %>%
  st_transform(crs = 3857) %>%
  mutate(area_wm = as.numeric(st_area(.)))

tbl_ee <- world_ee_8857 %>%
  st_drop_geometry() %>%
  group_by(CONTINENT) %>%
  summarise(area_ee = sum(area_ee, na.rm = TRUE)) %>%
  mutate(Equal_Earth_pct = round(100 * area_ee / sum(area_ee), 1)) %>%
  select(CONTINENT, Equal_Earth_pct)

tbl_wm <- world_wm_3857 %>%
  st_drop_geometry() %>%
  group_by(CONTINENT) %>%
  summarise(area_wm = sum(area_wm, na.rm = TRUE)) %>%
  mutate(Web_Mercator_pct = round(100 * area_wm / sum(area_wm), 1)) %>%
  select(CONTINENT, Web_Mercator_pct)

q2_table <- tbl_wm %>%
  left_join(tbl_ee, by = "CONTINENT") %>%
  arrange(desc(Equal_Earth_pct))

cat("\n--- Q2.1: Continent Area Share (%) ---\n")
print(q2_table)

map_wm <- ggplot() +
  geom_sf(data = world_wm_3857, aes(fill = solar_share_elec), color = "white", linewidth = 0.1) +
  scale_fill_viridis_c(option = "plasma", na.value = "grey85", name = "Solar Share (%)") +
  labs(title = "Web Mercator (EPSG:3857)",
       subtitle = "Solar share of electricity, 2023") +
  theme_minimal(base_size = 9) +
  theme(axis.text = element_blank(), legend.position = "bottom")

map_ee <- ggplot() +
  geom_sf(data = world_ee_8857, aes(fill = solar_share_elec), color = "white", linewidth = 0.1) +
  scale_fill_viridis_c(option = "plasma", na.value = "grey85", name = "Solar Share (%)") +
  labs(title = "Equal Earth (EPSG:8857)",
       subtitle = "Solar share of electricity, 2023") +
  theme_minimal(base_size = 9) +
  theme(axis.text = element_blank(), legend.position = "bottom")

q2_compare <- (map_wm + map_ee) +
  plot_layout(guides = "collect") +
  plot_annotation(
    title = "Solar Share of Electricity Generation (2023): Projection Comparison",
    caption = "Source: Our World in Data & Natural Earth (1:110m) | Gray = No data"
  ) &
  theme(legend.position = "bottom")

print(q2_compare)

ggsave("outputs/q2_projection_comparison.svg", plot = q2_compare, width = 12, height = 5.5)
cat("\nQ2 Map saved to: outputs/q2_projection_comparison.svg\n")
  
# QUESTION 3: Mapping change (2013 to 2023)
# ==========================================

solar_13_23 <- solar %>%
  filter(year %in% c(2013, 2023),
         !is.na(solar_share_elec),
         !is.na(iso_code),
         iso_code != "",
         !str_starts(iso_code, "OWID_")) %>%
  select(iso_code, country, year, solar_share_elec) %>%
  pivot_wider(names_from = year, values_from = solar_share_elec, names_prefix = "y_") %>%
  filter(!is.na(y_2013) & !is.na(y_2023)) %>%
  mutate(change_pp = y_2023 - y_2013)


world_change <- world %>%
  filter(ADMIN != "Antarctica") %>%
  left_join(solar_13_23, by = c("ISO_A3_EH" = "iso_code")) %>%
  st_transform(crs = 8857)


on_map_change <- world_change %>% st_drop_geometry() %>% filter(!is.na(change_pp))
n_countries <- nrow(on_map_change)
n_fall <- sum(on_map_change$change_pp < 0)
max_row <- on_map_change %>% slice_max(change_pp, n = 1)
est_change <- on_map_change %>% filter(ISO_A3_EH == "EST")

cat("\n--- Q3.1: Change in Solar Share (2013 to 2023) ---\n")
cat("Countries on the map with a change:", n_countries, "\n")
cat("Countries showing a fall (< 0 pp):", n_fall, "\n")
cat("Largest increase:", max_row$ADMIN, "(", round(max_row$change_pp, 2), "percentage points )\n")
cat("Focus country (Estonia - EST) change:", round(est_change$change_pp, 2), "pp (2013:", est_change$y_2013, "% -> 2023:", est_change$y_2023, "%)\n")

max_abs <- max(abs(on_map_change$change_pp), na.rm = TRUE)

q3_map <- ggplot() +
  geom_sf(data = world_change, aes(fill = change_pp), color = "white", linewidth = 0.15) +
  geom_sf(data = world_change %>% filter(ISO_A3_EH == "EST"), fill = NA, color = "black", linewidth = 0.5) +
  scale_fill_gradient2(
    low = "#b2182b", mid = "white", high = "#2166ac",
    midpoint = 0,
    na.value = "grey85",
    name = "Change (pp)"
  ) +
  labs(
    title = "Change in Solar Share of Electricity Generation (2013–2023)",
    subtitle = "Equal Earth projection (EPSG:8857) | Diverging palette centered at 0 percentage points | Estonia outlined in black",
    caption = "Source: Our World in Data & Natural Earth (1:110m) | Gray = No data"
  ) +
  theme_minimal(base_size = 11) +
  theme(
    legend.position = "bottom",
    axis.text = element_blank(),
    panel.grid = element_line(color = "grey90", linewidth = 0.2)
  )

print(q3_map)
ggsave("outputs/q3_solar_change_2013_2023.svg", plot = q3_map, width = 10, height = 6)
cat("\nQ3 Map saved to: outputs/q3_solar_change_2013_2023.svg\n")

# BONUS: Dorling Cartogram (2023 Population)
# ==========================================
library(cartogram)

wdi <- read_csv("https://raw.githubusercontent.com/rafi-amiruddin/DVTE/main/data/wdi_multi.csv",
                show_col_types = FALSE)

pop_2023 <- wdi %>%
  filter(year == 2023) %>%
  select(iso3, pop) %>%
  filter(!is.na(pop), pop > 0)

world_pop <- best_map %>%
  filter(ADMIN != "Antarctica") %>%
  left_join(pop_2023, by = c("ISO_A3_EH" = "iso3")) %>%
  filter(!is.na(pop)) %>%
  st_transform(crs = 8857)

set.seed(42)
dorling <- cartogram_dorling(world_pop, weight = "pop")

bonus_map <- ggplot() +
  geom_sf(data = dorling, aes(fill = solar_share_elec), color = "white", linewidth = 0.2) +
  scale_fill_viridis_c(
    option = "plasma",
    na.value = "grey85",
    name = "Solar Share (%)"
  ) +
  labs(
    title = "Solar Share of Electricity (2023): Dorling Cartogram by Population",
    subtitle = "Circle area proportional to 2023 population | Equal Earth projection (EPSG:8857)",
    caption = "Source: Our World in Data, WDI & Natural Earth (1:110m) | Gray = No data"
  ) +
  theme_minimal(base_size = 11) +
  theme(
    legend.position = "bottom",
    axis.text = element_blank(),
    panel.grid = element_blank()
  )

print(bonus_map)
ggsave("outputs/bonus_dorling_cartogram_2023.svg", plot = bonus_map, width = 10, height = 6)
cat("\nBonus Map saved to: outputs/bonus_dorling_cartogram_2023.svg\n")