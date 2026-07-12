import 'package:cloud_firestore/cloud_firestore.dart';

/// Safely converts a Firestore field into a [DateTime]. Returns null for
/// anything that isn't a [Timestamp] (e.g. an unresolved server-timestamp
/// sentinel on a just-written local snapshot), which keeps `fromMap` robust.
DateTime? tsToDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
