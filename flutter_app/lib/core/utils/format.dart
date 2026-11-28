String money(num v) => '\$${v.toStringAsFixed(2)}';

String _two(int n) => n.toString().padLeft(2, '0');

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String shortDate(DateTime? d) => d == null ? '-' : '${_months[d.month - 1]} ${d.day}, ${d.year}';

String dateTime(DateTime? d) => d == null ? '-' : '${shortDate(d)}  ${_two(d.hour)}:${_two(d.minute)}';

String capitalize(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

