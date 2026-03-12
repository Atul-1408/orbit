// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_journal_entry.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class LocalJournalEntryAdapter extends TypeAdapter<LocalJournalEntry> {
  @override
  final int typeId = 0;

  @override
  LocalJournalEntry read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return LocalJournalEntry()
      ..id = fields[0] as int?
      ..content = fields[1] as String
      ..mood = fields[2] as String
      ..tags = (fields[3] as List).cast<String>()
      ..date = fields[4] as DateTime
      ..sentimentScore = fields[5] as double
      ..isSynced = fields[6] as bool
      ..serverId = fields[7] as String?;
  }

  @override
  void write(BinaryWriter writer, LocalJournalEntry obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.content)
      ..writeByte(2)
      ..write(obj.mood)
      ..writeByte(3)
      ..write(obj.tags)
      ..writeByte(4)
      ..write(obj.date)
      ..writeByte(5)
      ..write(obj.sentimentScore)
      ..writeByte(6)
      ..write(obj.isSynced)
      ..writeByte(7)
      ..write(obj.serverId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocalJournalEntryAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
