import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';

/// Static company reference data behind the stock page's fundamentals.
///
/// Values are rounded, indicative figures for a simulator (labelled as
/// such in the UI), not live disclosures. Price-based ratios are computed
/// from the live LTP, so they move with the market.
@immutable
final class StockProfile {
  const StockProfile({
    required this.sector,
    required this.about,
    required this.sharesCrore,
    required this.eps,
    required this.bookValue,
    required this.dividend,
  });

  final String sector;
  final String about;

  /// Shares outstanding, in crore (10 million).
  final double sharesCrore;

  /// Trailing twelve-month earnings per share.
  final Money eps;
  final Money bookValue;

  /// Dividend per share over the last year.
  final Money dividend;

  /// Market capitalisation in ₹ crore at [ltp] (display-only `double`).
  double marketCapCrore(Money ltp) => ltp.paise / 100 * sharesCrore;

  double priceToEarnings(Money ltp) => ltp.paise / eps.paise;

  double priceToBook(Money ltp) => ltp.paise / bookValue.paise;

  /// Dividend yield in percent at [ltp].
  double dividendYield(Money ltp) => dividend.paise * 100 / ltp.paise;
}

abstract final class StockProfiles {
  static const Map<String, StockProfile> _profiles = {
    'RELIANCE': StockProfile(
      sector: 'Oil, Gas & Consumable Fuels',
      about:
          'Conglomerate spanning oil-to-chemicals, retail and digital '
          'services, including one of India\'s largest telecom networks.',
      sharesCrore: 1353.2,
      eps: Money(5150),
      bookValue: Money(62000),
      dividend: Money(550),
    ),
    'TCS': StockProfile(
      sector: 'IT Services & Consulting',
      about:
          'IT services, consulting and business solutions company serving '
          'clients across banking, retail, manufacturing and more.',
      sharesCrore: 361.8,
      eps: Money(13400),
      bookValue: Money(26000),
      dividend: Money(12600),
    ),
    'INFY': StockProfile(
      sector: 'IT Services & Consulting',
      about:
          'Global provider of digital services and consulting, with a '
          'large offshore delivery footprint.',
      sharesCrore: 415.2,
      eps: Money(6400),
      bookValue: Money(23000),
      dividend: Money(4200),
    ),
    'HDFCBANK': StockProfile(
      sector: 'Private Sector Bank',
      about:
          'India\'s largest private sector bank by assets, offering retail, '
          'wholesale and treasury banking services.',
      sharesCrore: 1530.0,
      eps: Money(4600),
      bookValue: Money(33000),
      dividend: Money(1100),
    ),
    'ICICIBANK': StockProfile(
      sector: 'Private Sector Bank',
      about:
          'Large private sector bank with retail, corporate and '
          'international banking, plus insurance and asset management arms.',
      sharesCrore: 713.0,
      eps: Money(6700),
      bookValue: Money(40000),
      dividend: Money(1100),
    ),
    'SBIN': StockProfile(
      sector: 'Public Sector Bank',
      about:
          'India\'s largest public sector bank, with the widest branch '
          'network in the country.',
      sharesCrore: 892.5,
      eps: Money(8600),
      bookValue: Money(52000),
      dividend: Money(1590),
    ),
    'ITC': StockProfile(
      sector: 'FMCG',
      about:
          'Diversified business across cigarettes, packaged foods, '
          'paperboards, agri-business and hotels.',
      sharesCrore: 1251.5,
      eps: Money(1600),
      bookValue: Money(6000),
      dividend: Money(1435),
    ),
    'LT': StockProfile(
      sector: 'Construction & Engineering',
      about:
          'Engineering and construction major spanning infrastructure, '
          'heavy engineering, defence and technology services.',
      sharesCrore: 137.5,
      eps: Money(11000),
      bookValue: Money(69000),
      dividend: Money(3400),
    ),
    'BHARTIARTL': StockProfile(
      sector: 'Telecom Services',
      about:
          'Telecom operator offering mobile, broadband and enterprise '
          'services in India and several other countries.',
      sharesCrore: 600.0,
      eps: Money(5500),
      bookValue: Money(20000),
      dividend: Money(1600),
    ),
    'AXISBANK': StockProfile(
      sector: 'Private Sector Bank',
      about:
          'Private sector bank serving retail, SME and corporate customers '
          'through a nationwide branch network.',
      sharesCrore: 310.0,
      eps: Money(8500),
      bookValue: Money(60000),
      dividend: Money(100),
    ),
  };

  static StockProfile? of(String symbol) => _profiles[symbol];
}
