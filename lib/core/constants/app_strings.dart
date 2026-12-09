/// User-facing copy. Kept in one place so it can move to ARB / gen-l10n
/// without touching widgets.
abstract final class AppStrings {
  static const String appName = 'Trading App';

  // Navigation
  static const String navWatchlist = 'Watchlist';
  static const String navMarket = 'Market';
  static const String navHoldings = 'Holdings';
  static const String navOrders = 'Orders';

  // Common
  static const String cancel = 'Cancel';
  static const String save = 'Save';
  static const String create = 'Create';
  static const String delete = 'Delete';
  static const String rename = 'Rename';
  static const String done = 'Done';
  static const String undo = 'Undo';
  static const String ltp = 'LTP';
  static const String qty = 'Qty.';
  static const String avg = 'Avg.';
  static const String cur = 'Cur.';
  static const String somethingWentWrong = 'Something went wrong';
  static const String pageNotFound = 'Page not found';
  static const String unknownStock = 'Unknown stock';

  // Market
  static const String marketTitle = 'Market';
  static const String live = 'LIVE';
  static const String paused = 'PAUSED';
  static const String feedSettings = 'Feed settings';
  static const String tickRate = 'Tick rate per stock';
  static String ticksPerSecond(String rate) => '$rate/s';
  static String overallTickRate(String rate) => '≈ $rate ticks/s overall';
  static const String pauseFeed = 'Pause feed';
  static const String resumeFeed = 'Resume feed';
  static const String stressHint =
      '5+ ticks/s per stock is a stress test (50+ ticks/s overall).';

  // Watchlist
  static const String newWatchlist = 'New watchlist';
  static const String renameWatchlist = 'Rename watchlist';
  static const String deleteWatchlist = 'Delete watchlist';
  static String deleteWatchlistMessage(String name) =>
      'Delete "$name"? This cannot be undone.';
  static const String watchlistName = 'Watchlist name';
  static const String addStocks = 'Add stocks';
  static const String editStocks = 'Edit stocks';
  static const String selectStocks = 'Select stocks';
  static String selectedCount(int count) => '$count selected';
  static const String emptyWatchlistTitle = 'This watchlist is empty';
  static const String emptyWatchlistMessage =
      'Add stocks to track their live prices here.';
  static const String noWatchlistsTitle = 'No watchlists yet';
  static const String noWatchlistsMessage =
      'Create a watchlist to start tracking stocks.';
  static String removedFromWatchlist(String symbol) => '$symbol removed';
  static const String errorNameEmpty = 'Name cannot be empty';
  static const String errorNameTaken = 'A watchlist with this name exists';
  static String errorNameTooLong(int max) => 'Use at most $max characters';
  static String errorTooManyWatchlists(int max) =>
      'You can have at most $max watchlists';

  // Order ticket
  static const String buy = 'Buy';
  static const String sell = 'Sell';
  static const String quantity = 'Quantity';
  static const String marketPrice = 'Market price';
  static const String orderValue = 'Order value';
  static const String availableBalance = 'Available balance';
  static const String sharesHeld = 'Shares held';
  static const String marketOrderNote =
      'Market order · executes at the live LTP at the moment you submit.';
  static String submitOrder(String side, String symbol) => '$side $symbol';
  static const String errorQtyRequired = 'Enter a quantity';
  static const String errorQtyWhole = 'Quantity must be a whole number';
  static const String errorQtyPositive = 'Quantity must be greater than zero';
  static String errorQtyMax(String max) => 'Maximum quantity per order is $max';
  static String errorInsufficientFunds(String shortfall) =>
      'Insufficient balance · short by $shortfall';
  static String errorInsufficientHoldings(String held) =>
      'You can sell at most $held shares';
  static const String errorNoHoldings = "You don't hold this stock";
  static const String errorOrderFailed = 'Order failed. Please try again.';

  // Price chart
  static const String rangeDay = 'Today';
  static const String rangeWeek = 'Past week';
  static const String rangeMonth = 'Past month';
  static const String rangeYear = 'Past year';
  static const String rangeFiveYears = 'Past 5 years';
  static const String chartHigh = 'H';
  static const String chartLow = 'L';
  static const String now = 'Now';
  static String chartSemantics(
    String symbol,
    String range,
    String high,
    String low,
  ) => '$symbol price, ${range.toLowerCase()}. High $high, low $low.';

  // Stock page
  static const String overview = 'Overview';
  static const String yourInvestment = 'Your investment';
  static const String shares = 'Shares';
  static const String avgPrice = 'Avg. price';
  static const String returns = 'Returns';
  static const String performance = 'Performance';
  static const String todaysLow = "Today's low";
  static const String todaysHigh = "Today's high";
  static const String week52Low = '52W low';
  static const String week52High = '52W high';
  static const String open = 'Open';
  static const String prevClose = 'Prev. close';
  static const String lowerCircuit = 'Lower circuit';
  static const String upperCircuit = 'Upper circuit';
  static const String fundamentals = 'Fundamentals';
  static const String marketCap = 'Market cap';
  static const String peRatio = 'P/E ratio';
  static const String pbRatio = 'P/B ratio';
  static const String dividendYield = 'Dividend yield';
  static const String epsTtm = 'EPS (TTM)';
  static const String bookValue = 'Book value';
  static const String about = 'About';
  static const String sector = 'Sector';
  static const String simulatedData =
      'Simulated market data and indicative fundamentals, for demo only. '
      'BSE prices are derived from the NSE feed.';

  // Confirmation
  static const String orderExecuted = 'Order executed';
  static const String orderNotFound = 'Order not found';
  static const String executedPrice = 'Executed price';
  static const String exchange = 'Exchange';
  static const String side = 'Side';
  static const String time = 'Time';
  static const String orderId = 'Order ID';
  static const String realisedPnl = 'Realised P&L';
  static const String viewHoldings = 'View holdings';

  // Holdings
  static const String invested = 'Invested';
  static const String currentValue = 'Current value';
  static const String totalPnl = 'Total P&L';
  static const String walletBalance = 'Wallet balance';
  static const String sortBy = 'Sort by';
  static const String sortPnl = 'P&L';
  static const String sortSymbol = 'Symbol';
  static const String sortCurrentValue = 'Current value';
  static const String allocation = 'Allocation';
  static const String allocationOther = 'Other';
  static String holdingsCount(int count) =>
      count == 1 ? '1 stock' : '$count stocks';
  static const String emptyHoldingsTitle = 'No holdings yet';
  static const String emptyHoldingsMessage =
      'Stocks you buy will appear here with live P&L.';

  // Orders
  static const String ordersTitle = 'Orders';
  static const String emptyOrdersTitle = 'No orders yet';
  static const String emptyOrdersMessage =
      'Orders you place will be listed here.';
}
