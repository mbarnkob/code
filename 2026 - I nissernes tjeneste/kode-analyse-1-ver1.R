#I nissernes tjeneste julekort analyse #1

## 0) Pakker

library(readr)
library(dplyr)
library(ggplot2)
library(ggrepel)
library(patchwork)

## 1) Læs data

#setwd("~/Desktop") # <- MAC, sæt dette til placeringen af data-filen
setwd("C:/Julekort") # <- PC, sæt dette til placeringen af data-filen

#Indlæs 2026 data
df_2026 <- read.csv2("2026_kort_22dec.csv", 
                as.is = TRUE, 
                header = TRUE, 
                sep = ";", 
                row.names = NULL, 
                stringsAsFactors = FALSE)

#Indlæs 2025 data
df_2025 <- read.csv2("2025_kort_11dec.csv", 
                as.is = TRUE, 
                header = TRUE, 
                sep = ";", 
                row.names = NULL, 
                stringsAsFactors = FALSE)

#Omdøb kolonnener så de matcher formattet i 2026 data'erne
df_2025 <- df_2025 %>%
  rename(
    Kort_nummer = Kort_nr,
    Antal_total = Antal
  )

#korreger fejlkodet kort i 2025 datasæt
df_2025 <- df_2025 %>%
  mutate(
    Antal_symboler = case_when(
      Kort_nummer %in% c(3, 35, 38) ~ 2,   #kort 3, 35, 38 skal være 2 symboler istedet for 1
      .default = Antal_symboler
    )
  )

#check alt ser okay ud
str(df_2025)
str(df_2026)

## 2) Udregn frekvens og gennemsnit

df_2025 <- df_2025 %>%
  mutate(frequency = Antal_total / sum(Antal_total) * 100)

df_2025 %>%
  group_by(Antal_symboler) %>%
  summarise(
    mean_frequency  = mean(frequency, na.rm = TRUE),
    median_frequency = median(frequency, na.rm = TRUE),
    count = n()
  )

df_2026 <- df_2026 %>%
  mutate(frequency = Antal_total / sum(Antal_total) * 100)

df_2026 %>%
  group_by(Antal_symboler) %>%
  summarise(
    mean_frequency  = mean(frequency, na.rm = TRUE),
    median_frequency = median(frequency, na.rm = TRUE),
    count = n()
  )

#Tæl antal kort
sum(df_2025$Antal_total)
sum(df_2026$Antal_total)

df_opsummering <- bind_rows(
    "2025" = df_2025,
    "2026" = df_2026,
    .id = "Aar"
    ) %>%
    count(Aar, Antal_symboler, name = "Antal") %>%
    group_by(Aar) %>%
      mutate(Procent = Antal / sum(Antal)) %>%
    ungroup()

df_opsummering

df_total <- df_opsummering %>%
  group_by(Aar) %>%
  summarise(Total = sum(Antal))

## 3) Visualisering af data

pos <- position_jitter(width = 0.3, seed = 2)

plot_2026_sandsyn <- ggplot(df_2026, aes(
  x = factor(Antal_symboler),
  y = frequency,
  label = Kort_nummer,
  color = factor(Antal_symboler)
)) +
  geom_jitter(size = 3, position = pos) +
  stat_summary(
    fun = mean,
    geom = "crossbar",
    width = 0.6,
    color = "red",
    size = 0.8
  ) +
  geom_text_repel(position = pos, size = 3, box.padding = 0.5, max.overlaps = Inf, min.segment.length = 0) +
  scale_y_continuous(labels = function(x) paste0(x, "%")) +
  labs(
    x = "Antal symboler på kort",
    y = "Sandsynlighed (%)",
    title = "Sandsynlighed for et 'I nissernes tjeneste' (2026) kort",
    color = "Antal symboler"
  )

plot_2026_sandsyn

plot_2025_sandsyn <- ggplot(df_2025, aes(
  x = factor(Antal_symboler),
  y = frequency,
  label = Kort_nummer,
  color = factor(Antal_symboler)
)) +
  geom_jitter(size = 3, position = pos) +
  stat_summary(
    fun = mean,
    geom = "crossbar",
    width = 0.6,
    color = "red",
    size = 0.8
  ) +
  geom_text_repel(position = pos, size = 3, box.padding = 0.5, max.overlaps = Inf, min.segment.length = 0) +
  scale_y_continuous(labels = function(x) paste0(x, "%")) +
  labs(
    x = "Antal symboler på kort",
    y = "Sandsynlighed (%)",
    title = "Sandsynlighed for et 'Valdes jul' (2025) kort",
    color = "Antal symboler"
  )

plot_2025_sandsyn


plot_totalkort <- ggplot(df_total, aes(x = Aar, y = Total, fill = factor(Aar))) +
  geom_col(width = 0.6) +
  geom_text(aes(label = Total), vjust = -0.4) +
  scale_y_continuous(expand = expansion(mult = c(0, 0.1))) +
  labs(x = "År", y = "Antal", title = "Total antal kort", fill = "År")

plot_totalkort


plot_antal <- ggplot(df_opsummering,
                  aes(x = factor(Antal_symboler), y = Antal, fill = factor(Aar))) +
  geom_col(position = position_dodge(width = 0.8), width = 0.8) +
  scale_y_continuous(limits = c(0, 40)) + 
  labs(x = "Antal symboler på kort", 
       y = "Antal",
       title = "Antal kort per symbol", 
       fill = "År") +
  geom_text(aes(label = Antal),
            position = position_dodge(width = 0.8),
            vjust = -0.4)

plot_antal

plot_procent <- ggplot(df_opsummering,
                    aes(x = factor(Antal_symboler), y = Procent, fill = factor(Aar))) +
  geom_col(position = position_dodge(width = 0.8), width = 0.8) +
  scale_y_continuous(labels = scales::label_percent(), limits = c(0, 0.6)) +
  labs(x = "Antal symboler på kort", 
       y = "Procent",
       title = "Procent kort per symbol",
       fill = "År") +
  geom_text(aes(label = scales::percent(Procent, accuracy = 1)),
            position = position_dodge(width = 0.8),
            vjust = -0.4,
            size = 3.5)

plot_procent

## 4) Sammensæt komplet figur

#Brug af patchwork til at lave samlet figur
bottom <- (plot_2025_sandsyn | plot_2026_sandsyn) + 
          plot_layout(guides = "collect", widths = c(1, 1)) + 
          scale_y_continuous(limits = c(0, 5))

top <- (plot_totalkort | plot_antal | plot_procent) + 
          plot_layout(guides = "collect", widths = c(1,2,2))  # 20%, 40%, 40%
  

Figur1 <- (top / bottom) +
  plot_annotation(tag_levels = "A")

Figur1
