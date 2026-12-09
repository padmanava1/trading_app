# Trading App

A Flutter trading simulator for 10 NSE stocks. It has watchlists, a live market overview, a Buy/Sell ticket, and holdings with live P&L. All of it runs on a mock market-data feed, with no backend.

## Demo video

▶ **[Watch the walkthrough (7 min)](https://drive.google.com/file/d/115rxP43jkDAsgwG2BWxD5G7d2proZNiM/view?usp=sharing)**

The video was recorded on a real Android phone from a fresh install, with voice-over. It shows each feature end-to-end, in the order of the brief:

| Time | Feature | What it shows |
|------|---------|---------------|
| 0:16 | Watchlists | Create (empty name rejected), the empty state, picking from all 10 stocks, the same price in two lists, drag to reorder, swipe to remove with Undo, rename, delete with confirmation, a full restart keeps everything, and a row opens the prefilled ticket |
| 2:08 | Live prices | Green/red flash per tick, tick rate raised to 50 and then 200 ticks/s, prices current after leaving the tab, pausing the feed shows one source of truth everywhere, and the stock page (1D–5Y, NSE/BSE) |
| 3:47 | Buy/Sell ticket | Prefilled with live LTP and order value; zero, fractional and blank quantities, overspending and selling an unheld stock are all blocked inline; a buy with its confirmation, then a second buy that recalculates the average price |
| 5:09 | Holdings | Live P&L per row, the summary equal to the sum of the rows, the allocation donut, sorting by P&L, current value and symbol; selling more than held is blocked; selling all removes the holding; the order history; a restart restores everything |

## Run

```bash
flutter pub get
flutter run
```

No extra setup is needed. There's no code generation, no API keys, no login, and no runtime font downloads. The project was built and tested on Flutter 3.32 (stable) / Dart 3.8.

### Running in Chrome

```bash
flutter run -d chrome --web-port=8080
```

On the web, data is stored in the browser's IndexedDB, which is scoped to the page's origin (`localhost:<port>`). Without `--web-port`, Flutter picks a new port on each run, so a fresh run starts with empty storage. To test persistence across restarts, keep the port fixed and either reload the page (F5), or close the Chrome window and run the command again.

```bash
flutter test      # 57 unit + widget tests
flutter analyze   # strict lints, zero issues
flutter build apk --release --split-per-abi   # smallest per-ABI APKs
```

## Features

| Tab | What it does |
| --- | --- |
| **Watchlist** | Multiple lists (create / rename / delete). Add stocks via a picker, drag to reorder, and swipe to remove (with undo). Rows show live LTP, change, and change %. Tap a row to open the ticket. |
| **Market** | All 10 stocks with live prices and a sparkline of today's session. Tap a row for the **stock page**. Each cell flashes green on an up-move and red on a down-move. The **Feed settings** sheet (sliders icon, top right) sets the tick rate from 0.5 to 20 ticks/s per stock, with presets for stress testing, and can pause the feed. |
| **Holdings** | A summary at the top (invested, current value, total P&L in ₹ and %, wallet), then an allocation donut showing how current value splits across holdings. Rows show qty, avg cost, LTP, current value, and P&L in ₹ and %. Sort by P&L (default, descending), symbol, or current value; picking the active field again flips the direction. Tap a row to open the ticket, which defaults to Sell. |
| **Orders** | Executed order history. Tap an order to see its receipt. |

The **stock page** (from a Market row, or the Overview chart icon on the ticket) works like a broker app's stock screen. It has:
- the live price with an **NSE / BSE** toggle, and the change over the selected range;
- a chart with **1D · 1W · 1M · 1Y · 5Y** tabs (hover or drag to read any point);
- your position, if you hold the stock;
- **Performance:** today's and the 52-week range, open, previous close, and circuit limits;
- **Fundamentals:** market cap, P/E, P/B, dividend yield, EPS, and book value;
- **About**, and red **Sell** / green **Buy** buttons.

Watchlist and Holdings rows open the ticket directly, as the spec requires.

The **ticket** shows the NSE/BSE toggle and today's live chart (the dashed line is the previous close), then a Buy/Sell toggle and a quantity input with steppers. The LTP and order value update live. Validation errors appear inline. Submitting fills at the LTP at that moment and then shows a confirmation screen.

Persisted across restarts: watchlists, wallet balance, holdings, and order history (the last 500 orders). The starting wallet balance is ₹10,00,000. Chart history is kept in memory only, and each launch backfills it from the mock feed.

## Architecture

```
lib/
├── main.dart                 bootstrap: open storage, start feed, run app
├── app/                      MaterialApp, go_router config, bottom-nav shell
├── core/
│   ├── constants/            AppConstants, FeedConstants, StorageKeys, AppStrings
│   ├── money/                Money value type (integer paise)
│   ├── storage/              KeyValueStore interface (Hive CE + in-memory)
│   ├── theme/                colours, AppPalette extension, typography, dimens
│   ├── utils/                formatters (₹, Indian grouping, %, dates)
│   └── widgets/              reusable widgets (FlashOnChange, PriceChangeText,
│                             EmptyState, InfoRow, dialogs, PrimaryButton, …)
└── features/
    ├── market/               feed contract + mock feed, QuoteBook, market screen
    ├── trading/              account aggregate, order rules, ticket, orders
    ├── watchlist/            watchlist model, repository, notifier, screens
    ├── portfolio/            holding valuation, sorting, allocation, holdings screen
    └── stock/                stock page (chart ranges, performance, fundamentals)
```

Each feature is split into `domain` (pure Dart models and rules), `data` (repositories and the feed), `application` (Riverpod providers and notifiers), and `presentation` (screens and widgets). Dependencies point one way: `stock → portfolio → trading → market → core`.

**State management:** Riverpod 3 (`flutter_riverpod`), without code generation.
**Persistence:** Hive CE, behind a small `KeyValueStore` interface that stores JSON strings, so there are no type adapters and no codegen. Tests swap in an in-memory store.
**Navigation:** go_router with `StatefulShellRoute.indexedStack`, so each tab keeps its state.

## Design decisions

### Money / decimals
- All money is `Money`, an **integer number of paise**. No `double` is ever used in monetary math, and formatting reads straight from the paise integer with Indian grouping (`₹12,34,567.80`).
- Holdings store the exact **total invested** rather than an average price. The average cost is derived and rounded only for display, so repeated buys never accumulate rounding drift.
- A partial sell reduces the cost basis with one proportional rounding step (`invested × remaining ÷ qty`). Realised P&L is recorded on the sell order.
- Prices move in NSE's ₹0.05 tick size.
- Percentages are `double` because they're display-only.

### Mock feed (single source of truth)
- `MarketFeed` is an interface, and `MockMarketFeed` implements it with a **mean-reverting random walk**. Each tick picks a random stock, applies a Gaussian shock, quantises to ₹0.05, and clamps to a ±10 % circuit band around the previous close.
- The tick rate is set in **ticks per second per stock**, and fractional rates carry over between packets. Ticks are delivered in **packets every 50 ms**, like an exchange broadcast. Downstream work is therefore capped at 20 updates/s no matter how high the tick rate goes, and that cap is what keeps 200 ticks/s smooth.
- The timer runs only while something is subscribed and the feed isn't paused.
- `QuoteBook` holds the latest quote per symbol and is kept subscribed for the app's lifetime. Every price in the app, including the ticket fill price, comes from it. Each quote also tracks today's open, high, and low. These change only on a new extreme, so they add no rebuilds.
- **BSE** quotes are derived from the same feed with a fixed per-symbol spread of one or two ticks, so there is still exactly one price source. Orders fill at the chosen exchange's LTP and record the exchange; orders saved before this change load as NSE.
- **Past prices** (1W–5Y) come from `MockPriceHistory`. It generates daily closes *backwards* from the feed's previous close, so the history always joins today's prices. It is seeded with a stable FNV-1a hash of the symbol (written to stay exact under JavaScript), so a stock's past looks the same on every launch. 1W and 1M add intraday points on a Brownian bridge, which still lands exactly on each day's close.

### Realtime rendering under load
- `quoteProvider(symbol)` `select`s one symbol out of the quote book. Applying a packet is copy-on-write, and untouched quotes keep their identity, so **a tick for TCS rebuilds only TCS's price cell**. Not even the row around it rebuilds: the row watches only the sign of the day change, for its sparkline colour. A widget test verifies this with `debugOnRebuildDirtyWidget`, and a rebuild count on a phone matched it (one price-cell rebuild per tick, none for other rows).
- Rows have fixed extents (`itemExtent` / `SliverFixedExtentList`), so scrolling skips layout measurement.
- The flash is drawn by a `CustomPainter` driven by the animation, behind a `RepaintBoundary`, so it repaints each frame without rebuilding any widget.
- Numbers use **tabular figures**, so digits don't jitter as they change.
- Hidden tabs do no per-tick work: their tickers are disabled and Riverpod pauses their listeners. They pick up the current quote the moment they become visible, so there are no stale prices after navigating back.
- On Holdings, the list itself watches only the **sorted symbol order**, which is a value-compared object. It rebuilds only when rows actually swap places, such as a row crossing from loss to gain. Rows update themselves. The summary and the rows derive from the same per-symbol valuations, so **the summary always equals the sum of the rows**.
- On the ticket, each section (price, quantity error, summary, error banner, submit bar) watches only its own slice of the live preview.

### Charts
- Everything is drawn with `CustomPainter`, with no chart dependency. Each chart sits behind a `RepaintBoundary`.
- **Today (1D)** is sampled from the quote book every 15 s, keeping up to one full NSE session (1,500 samples per symbol, stored as `Int32List` paise, ~60 KB in total). The sampling clock is independent of the tick rate, so chart cost stays the same at 200 ticks/s. On launch, the feed backfills the last 2 hours of the session with aggregated walk steps, ending exactly at the first LTP.
- **Ranges:** 1D follows the session, 1W uses 15-minute points, 1M about hourly, 1Y daily closes, and 5Y weekly. Longer ranges are computed once per symbol and cached. The line's tip follows every tick on every range. Colour and the header's change follow the range (1D: vs previous close; others: vs the range's first point). The 52-week range combines the past year's closes with today's live high and low.
- **Sparklines** watch only the sampled history, and their row rebuilds them only when the day change flips sign, so they add no per-tick work under stress.
- **Allocation donut:** shares are integer tenths of a percent, rounded with the largest-remainder method so they always add up to exactly 100.0%. The provider is value-compared, so the donut repaints only when a displayed share changes. Slices are ordered (and coloured) by **amount invested**, which changes only on orders, so slices don't jump around or swap colours as prices move. Past 5 holdings, the rest fold into a neutral "Other". The legend names every slice, so identity never relies on colour alone, and the series colours were checked for colour-blind separation in both themes.

### Ticket validation
- Quantity accepts free text, and errors are explained inline: empty, fractional (`2.5`), negative, zero, or over the 1,00,000-share limit.
- A Buy is blocked when `qty × LTP` exceeds the balance, and the message shows the live shortfall. A Sell is blocked when the quantity is more than held.
- The rules are re-checked at submit against the **LTP at that instant**, because the price may have moved since the last render. Submit is disabled while invalid or already in flight, which prevents double orders.
- Cash, holdings, and the order log change in **one immutable step** (`TradingAccount.execute`) and are persisted in one write. If the write fails, the in-memory state rolls back.

### Watchlists
- Rows are keyed by symbol, so after a drag the row keeps its own price binding.
- A removed row's widget is disposed and stops listening.
- Two lists with the same stock read the same `quoteProvider`, so they always match.
- On first launch the app seeds "My Watchlist". Deleting every list is persisted as an empty state, and the seed is not recreated.
- Unknown or duplicate symbols in stored data are dropped on load.

### Robustness
- Corrupted storage values fall back to defaults per key, and a corrupted Hive box is recreated.
- Unknown routes and symbols show a not-found screen.
- Feed errors keep the last good prices.

### Size and memory
- The only runtime dependencies are `flutter_riverpod`, `go_router`, `hive_ce(_flutter)`, and `intl`.
- Inter is bundled in three weights (~1 MB), with no `google_fonts` runtime fetching. Material icons are tree-shaken, and `cupertino_icons` was removed.
- Order history is capped at 500 entries.

## Testing

| Area | Covered |
| --- | --- |
| Money & formatting | exactness, rounding, Indian grouping, signs |
| Feed | rate & packet cap, tick grid, circuit band, pause/resume (`fake_async`) |
| Quote book | identity preservation, no-op packets, last-tick-wins |
| Trading | buy/sell, avg cost, partial/full sell, P&L, rejections, history cap, fill at submit-time LTP, persistence across restart |
| Ticket | live order value / funds check on tick; inline fractional/negative/zero errors |
| Watchlists | CRUD + reorder + remove persist across restart, undo, name validation, bad stored data |
| Holdings | P&L sort re-orders on loss→gain crossing; summary == Σ rows; no list rebuild when order is unchanged |
| Rendering | one tick → only that symbol's price cell rebuilds (not its row or sparkline); the up/down flash picks the right colour, fades out, and rebuilds nothing while fading |
| Price history | backfill ends at first LTP and stays on the tick grid; interval sampling ignores intermediate ticks; capacity cap; today's open/high/low |
| Chart ranges | FNV-1a reference values; deterministic daily history ending at previous close; weekends skipped; bridge passes every close; each range's length and end |
| Exchanges | BSE spread is small and non-zero; BSE order fills at BSE price and survives restart; legacy orders load as NSE |
| Stock page | live price, range switch, NSE→BSE reprice, position card only when held, fundamentals and Buy/Sell |
| Navigation | the tab indicator lands on the new tab when "View holdings" switches tabs from the order confirmation |
| Allocation | shares sum to exactly 100.0%; fold into Other; order stable while values cross; no notify on sub-0.1% moves |

## Trying the stress scenario

Open **Market**, tap the **sliders icon** (top right), and pick **20/s**. That's 200 ticks/s across the market. Then scroll, switch tabs, and open a ticket. The UI stays responsive because state updates are capped per packet and only the changed cells rebuild. You can profile it with `flutter run --profile` and the DevTools performance overlay.
