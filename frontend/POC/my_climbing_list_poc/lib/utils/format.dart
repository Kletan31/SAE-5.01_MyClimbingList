import 'package:intl/intl.dart';

/// 2026-12-02 -> 02/12/2026
String formatDate(DateTime d) => DateFormat('dd/MM/yyyy').format(d);

/// 2026-12-02 -> 02 Dec 2026
String formatDateLongue(DateTime d) => DateFormat('dd MMM yyyy').format(d);

/// pluriel(1, 'séance') -> 'séance', pluriel(3, 'séance') -> 'séances'
String pluriel(int n, String mot) => n > 1 ? '${mot}s' : mot;
