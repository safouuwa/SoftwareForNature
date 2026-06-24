import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:archive/archive.dart';
import 'package:file_selector/file_selector.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:screenshot/screenshot.dart';

class ReportExporter {
  const ReportExporter._();

  static const double _pixelRatio = 2.0;
  static const int _docxImageWidthEmu = 6 * 914400;

  // renders the pages into pdf bytes (the slow part; run before the dialog)
  static Future<Uint8List> buildPdfBytes(List<ExportPage> pages) async {
    final images = await _capturePages(pages);
    return _buildPdf(images);
  }

  // renders the pages into docx bytes (the slow part; run before the dialog)
  static Future<Uint8List> buildDocxBytes(List<ExportPage> pages) async {
    final images = await _capturePages(pages);
    return _buildDocx(pages, images);
  }

  // shows a Save As dialog; returns the saved path, or null if cancelled
  static Future<String?> save({
    required String fileName,
    required Uint8List bytes,
    required String ext,
  }) async {
    final typeGroup = XTypeGroup(
      label: ext.toUpperCase(),
      extensions: [ext],
    );
    final location = await getSaveLocation(
      suggestedName: '$fileName.$ext',
      acceptedTypeGroups: [typeGroup],
    );
    if (location == null) return null;
    final path = location.path;
    final fullPath = path.toLowerCase().endsWith('.$ext') ? path : '$path.$ext';
    await File(fullPath).writeAsBytes(bytes);
    return fullPath;
  }

  // takes a screenshot of each page shown in the report
  static Future<List<Uint8List>> _capturePages(List<ExportPage> pages) async {
    final controller = ScreenshotController();
    final images = <Uint8List>[];
    for (final page in pages) {
      final bytes = await controller.captureFromWidget(
        MediaQuery(
          data: MediaQueryData(size: Size(page.width, page.height)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Material(
              color: Colors.white,
              child: SizedBox(
                width: page.width,
                height: page.height,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: page.child,
                ),
              ),
            ),
          ),
        ),
        delay: const Duration(milliseconds: 500),
        pixelRatio: _pixelRatio,
        targetSize: Size(page.width, page.height),
      );
      images.add(bytes);
    }
    return images;
  }


  static Future<Uint8List> _buildPdf(List<Uint8List> images) async {
    final doc = pw.Document();
    for (final imageBytes in images) {
      final image = pw.MemoryImage(imageBytes);
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (context) =>
              pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
        ),
      );
    }
    return doc.save();
  }


  static Uint8List _buildDocx(List<ExportPage> pages, List<Uint8List> images) {
    final archive = Archive();

    void addText(String name, String content) {
      final bytes = utf8.encode(content);
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
    }

    addText('[Content_Types].xml', _contentTypesXml);
    addText('_rels/.rels', _rootRelsXml);
    addText('word/document.xml', _documentXml(pages));
    addText('word/_rels/document.xml.rels', _documentRelsXml(images.length));

    for (var i = 0; i < images.length; i++) {
      final img = images[i];
      archive.addFile(
        ArchiveFile('word/media/image${i + 1}.png', img.length, img),
      );
    }

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }

  static const String _contentTypesXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Default Extension="png" ContentType="image/png"/>'
      '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
      '</Types>';

  static const String _rootRelsXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
      '</Relationships>';

  static String _documentRelsXml(int imageCount) {
    final rels = StringBuffer();
    for (var i = 1; i <= imageCount; i++) {
      rels.write(
        '<Relationship Id="rId$i" '
        'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" '
        'Target="media/image$i.png"/>',
      );
    }
    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '$rels</Relationships>';
  }

  static String _documentXml(List<ExportPage> pages) {
    final body = StringBuffer();
    for (var i = 0; i < pages.length; i++) {
      final page = pages[i];
      final id = i + 1;
      final cx = _docxImageWidthEmu;
      final cy = (cx * page.height / page.width).round();
      body.write(
        '<w:p><w:pPr><w:jc w:val="center"/></w:pPr><w:r><w:drawing>'
        '<wp:inline distT="0" distB="0" distL="0" distR="0">'
        '<wp:extent cx="$cx" cy="$cy"/>'
        '<wp:docPr id="$id" name="Image$id"/>'
        '<wp:cNvGraphicFramePr><a:graphicFrameLocks noChangeAspect="1"/></wp:cNvGraphicFramePr>'
        '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
        '<pic:pic><pic:nvPicPr><pic:cNvPr id="$id" name="Image$id"/><pic:cNvPicPr/></pic:nvPicPr>'
        '<pic:blipFill><a:blip r:embed="rId$id"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
        '<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$cx" cy="$cy"/></a:xfrm>'
        '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic>'
        '</a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>',
      );
      // page break between pages, but not after the last
      if (i < pages.length - 1) {
        body.write('<w:p><w:r><w:br w:type="page"/></w:r></w:p>');
      }
    }
    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<w:document '
        'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
        'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" '
        'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
        'xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">'
        '<w:body>$body'
        '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
        '<w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440"/></w:sectPr>'
        '</w:body></w:document>';
  }
}

// one page to render into the export
class ExportPage {
  const ExportPage({
    required this.child,
    this.width = 760,
    this.height = 520,
  });

  final Widget child;
  final double width;
  final double height;
}
