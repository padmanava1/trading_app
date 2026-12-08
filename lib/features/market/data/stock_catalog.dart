import '../../../core/money/money.dart';
import '../domain/stock.dart';

/// The fixed universe of 10 NSE stocks used throughout the app, with the
/// reference (previous close) prices the mock feed starts from.
abstract final class StockCatalog {
  static const List<Stock> stocks = [
    Stock(symbol: 'RELIANCE', name: 'Reliance Industries'),
    Stock(symbol: 'TCS', name: 'Tata Consultancy Services'),
    Stock(symbol: 'INFY', name: 'Infosys'),
    Stock(symbol: 'HDFCBANK', name: 'HDFC Bank'),
    Stock(symbol: 'ICICIBANK', name: 'ICICI Bank'),
    Stock(symbol: 'SBIN', name: 'State Bank of India'),
    Stock(symbol: 'ITC', name: 'ITC'),
    Stock(symbol: 'LT', name: 'Larsen & Toubro'),
    Stock(symbol: 'BHARTIARTL', name: 'Bharti Airtel'),
    Stock(symbol: 'AXISBANK', name: 'Axis Bank'),
  ];

  /// Starting prices in paise (all multiples of the ₹0.05 tick size).
  static const Map<String, Money> referencePrices = {
    'RELIANCE': Money(148050),
    'TCS': Money(305000),
    'INFY': Money(152040),
    'HDFCBANK': Money(99025),
    'ICICIBANK': Money(138560),
    'SBIN': Money(90515),
    'ITC': Money(40580),
    'LT': Money(392000),
    'BHARTIARTL': Money(205070),
    'AXISBANK': Money(121535),
  };

  static final Map<String, Stock> _bySymbol = {
    for (final stock in stocks) stock.symbol: stock,
  };

  static Iterable<String> get symbols => _bySymbol.keys;

  static bool contains(String symbol) => _bySymbol.containsKey(symbol);

  static Stock? bySymbol(String symbol) => _bySymbol[symbol];
}
