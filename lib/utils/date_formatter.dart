class DateFormatter {
  static String format(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) return '-';
    
    // Try to parse it as a formal DateTime
    DateTime? parsedDate = DateTime.tryParse(rawDate);
    
    if (parsedDate != null) {
      // It's a valid ISO date. Format it nicely (e.g., 19-09-2026)
      return "${parsedDate.day.toString().padLeft(2, '0')}-${parsedDate.month.toString().padLeft(2, '0')}-${parsedDate.year}";
    }
    
    // If tryParse fails (returns null), it means it's a free-text date like "November 2028".
    // Just return the original string.
    return rawDate;
  }
}
