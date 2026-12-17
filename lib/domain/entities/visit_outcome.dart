/// What happened at a shop visit.
///
/// [code] is the stable value that gets persisted and sent to the server.
/// Never rename a code: visits saved by older builds still use it.
enum VisitOutcome {
  orderPlaced('order_placed', 'Order placed'),
  followUp('follow_up', 'Follow-up'),
  noOrder('no_order', 'No order'),
  shopClosed('shop_closed', 'Shop closed');

  const VisitOutcome(this.code, this.label);

  final String code;
  final String label;

  static VisitOutcome fromCode(String code) =>
      VisitOutcome.values.firstWhere((outcome) => outcome.code == code, orElse: () => VisitOutcome.noOrder);
}
