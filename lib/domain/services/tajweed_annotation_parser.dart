import '../../data/models/quran_models.dart';

/// Parses AlQuran Cloud `quran-tajweed` bracket markup into coloured spans.
///
/// Example: `[h:1[ٱ]للَّهِ` becomes a grey hamzah span followed by plain text.
class TajweedAnnotationParser {
 const TajweedAnnotationParser();

 List<TajweedSegment> parse(String annotated, List<TajweedRule> rules) {
   final byCode = <String, TajweedRule>{for (final rule in rules) rule.code: rule};
   final segments = <TajweedSegment>[];
   final buffer = StringBuffer();
   var i = 0;

   void flush() {
     if (buffer.isEmpty) return;
     segments.add(TajweedSegment(ruleId: '', code: '', text: buffer.toString(), color: 'transparent'));
     buffer.clear();
   }

   while (i < annotated.length) {
     if (annotated[i] == '[') {
       final markerEnd = annotated.indexOf('[', i + 1);
       if (markerEnd != -1) {
         final textEnd = annotated.indexOf(']', markerEnd + 1);
         if (textEnd != -1) {
           final marker = annotated.substring(i + 1, markerEnd);
           final code = marker.split(':').first;
           final text = annotated.substring(markerEnd + 1, textEnd);
           flush();
           final rule = byCode[code];
           segments.add(TajweedSegment(
             ruleId: rule?.id ?? '',
             code: code,
             text: text,
             color: rule?.color ?? '#AAAAAA',
           ));
           i = textEnd + 1;
           continue;
         }
       }
     }
     buffer.write(annotated[i]);
     i++;
   }
   flush();
   return List.unmodifiable(segments);
 }
}
