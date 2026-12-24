import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

// Centraliza íconos HugeIcons para consistencia visual en toda la app
class AppIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color? color;

  const AppIcon(this.icon, {super.key, this.size = 22, this.color});

  @override
  Widget build(BuildContext context) {
    return Icon(icon, size: size, color: color ?? IconTheme.of(context).color);
  }
}

abstract final class AppIcons {
  static const IconData inventory = HugeIcons.strokeRoundedStore01;
  static const IconData sales = HugeIcons.strokeRoundedWallet01;
  static const IconData add = HugeIcons.strokeRoundedAdd01;
  static const IconData plus = HugeIcons.strokeRoundedPlusSign;
  static const IconData minus = HugeIcons.strokeRoundedMinusSign;
  static const IconData delete = HugeIcons.strokeRoundedDelete02;
  static const IconData edit = HugeIcons.strokeRoundedEdit02;
  static const IconData search = HugeIcons.strokeRoundedSearch01;
  static const IconData close = HugeIcons.strokeRoundedCancel01;
  static const IconData check = HugeIcons.strokeRoundedCheckmarkCircle02;
  static const IconData bookmark = HugeIcons.strokeRoundedBookmark02;
  static const IconData alert = HugeIcons.strokeRoundedAlert02;
  static const IconData receipt = HugeIcons.strokeRoundedReceiptDollar;
  static const IconData bag = HugeIcons.strokeRoundedShoppingBag01;
  static const IconData basket = HugeIcons.strokeRoundedShoppingBasket01;
  static const IconData pdf = HugeIcons.strokeRoundedPdf01;
  static const IconData printer = HugeIcons.strokeRoundedPrinter;
  static const IconData share = HugeIcons.strokeRoundedShare08;
  static const IconData menu = HugeIcons.strokeRoundedMenu01;
  static const IconData sidebar = HugeIcons.strokeRoundedSidebarLeft;
  static const IconData chevronDown = HugeIcons.strokeRoundedArrowDown01;
  static const IconData chevronUp = HugeIcons.strokeRoundedArrowUp01;
  static const IconData back = HugeIcons.strokeRoundedArrowLeft01;
  static const IconData more = HugeIcons.strokeRoundedMoreVertical;
  static const IconData calendar = HugeIcons.strokeRoundedCalendar03;
  static const IconData note = HugeIcons.strokeRoundedNote01;
  static const IconData clock = HugeIcons.strokeRoundedClock01;
  static const IconData card = HugeIcons.strokeRoundedCreditCard;
  static const IconData cash = HugeIcons.strokeRoundedMoney01;
  static const IconData transfer = HugeIcons.strokeRoundedBank;
  static const IconData package = HugeIcons.strokeRoundedPackage;
  static const IconData sun = HugeIcons.strokeRoundedSun01;
  static const IconData moon = HugeIcons.strokeRoundedMoon01;
  static const IconData system = HugeIcons.strokeRoundedComputer;
  static const IconData info = HugeIcons.strokeRoundedInformationCircle;
  static const IconData lock = HugeIcons.strokeRoundedLock;
  static const IconData refresh = HugeIcons.strokeRoundedRefresh;
  static const IconData user = HugeIcons.strokeRoundedUser;
  static const IconData tag = HugeIcons.strokeRoundedTag01;
  static const IconData food = HugeIcons.strokeRoundedRestaurant01;
  static const IconData layers = HugeIcons.strokeRoundedLayers01;
  static const IconData dollar = HugeIcons.strokeRoundedDollar01;
  static const IconData settings = HugeIcons.strokeRoundedSettings02;
  static const IconData copy = HugeIcons.strokeRoundedCopy01;
  static const IconData business = HugeIcons.strokeRoundedBuilding01;
  static const IconData bell = HugeIcons.strokeRoundedNotification02;
}
