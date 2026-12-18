#!/usr/bin/env osascript -l JavaScript
// Generates forty.icns (Option 2: Framed 40 + Split Space) as a monochrome
// macOS template icon (pure black + alpha) inside forty.bundle/Contents/Resources/.

ObjC.import("AppKit");
ObjC.import("Foundation");

function run(argv) {
  const fm = $.NSFileManager.defaultManager;
  const scriptDir = argv.length > 0 ? argv[0] : fm.currentDirectoryPath.js;
  const resourcesDir = `${scriptDir}/forty.bundle/Contents/Resources`;
  const outIcns = `${resourcesDir}/forty.icns`;

  fm.createDirectoryAtPathWithIntermediateDirectoriesAttributesError(resourcesDir, true, $(), $());

  const black = $.NSColor.colorWithSRGBRedGreenBlueAlpha(0, 0, 0, 1);

  function flipY(y, h) {
    return 32.0 - y - h;
  }

  function roundedRect(x, y, w, h, r) {
    return $.NSBezierPath.bezierPathWithRoundedRectXRadiusYRadius($.NSMakeRect(x, y, w, h), r, r);
  }

  function fillRR(x, y, w, h, r, color) {
    color.setFill;
    roundedRect(x, flipY(y, h), w, h, r).fill;
  }

  function strokeRR(x, y, w, h, r, lineWidth, color) {
    color.setStroke;
    const p = roundedRect(x, flipY(y, h), w, h, r);
    p.setLineWidth(lineWidth);
    p.stroke;
  }

  function drawTextCentered(str, cx, cyTop, fontSize, weight, color, kern) {
    const font = $.NSFont.systemFontOfSizeWeight(fontSize, weight);
    const attrs = $.NSMutableDictionary.dictionary;
    attrs.setObjectForKey(font, $.NSFontAttributeName);
    attrs.setObjectForKey(color, $.NSForegroundColorAttributeName);
    if (kern !== undefined && kern !== 0) {
      attrs.setObjectForKey($(kern), $.NSKernAttributeName);
    }
    const nsStr = $(str);
    const size = nsStr.sizeWithAttributes(attrs);
    const x = cx - size.width / 2.0;
    const cyAppKit = 32.0 - cyTop;
    const y = cyAppKit - size.height / 2.0 - font.descender * 0.15;
    nsStr.drawAtPointWithAttributes($.NSMakePoint(x, y), attrs);
  }

  // Option 2: Framed 40 + Split Space (32x32 logical coordinate space)
  function drawIcon(fg) {
    strokeRR(2.5, 4.5, 27.0, 23.0, 4.5, 2.0, fg);
    drawTextCentered("40", 16.0, 13.0, 13.5, $.NSFontWeightBold, fg, -0.4);
    fillRR(6.5, 22.0, 8.5, 2.3, 1.15, fg);
    fillRR(17.0, 22.0, 8.5, 2.3, 1.15, fg);
  }

  function renderPNGData(pixelSize, pointSize) {
    const rep = $.NSBitmapImageRep.alloc
      .initWithBitmapDataPlanesPixelsWidePixelsHighBitsPerSampleSamplesPerPixelHasAlphaIsPlanarColorSpaceNameBytesPerRowBitsPerPixel(
        $(), pixelSize, pixelSize, 8, 4, true, false, $.NSCalibratedRGBColorSpace, 0, 0
      );
    rep.setSize($.NSMakeSize(pointSize, pointSize));
    const ctx = $.NSGraphicsContext.graphicsContextWithBitmapImageRep(rep);
    $.NSGraphicsContext.saveGraphicsState;
    $.NSGraphicsContext.setCurrentContext(ctx);

    $.NSColor.clearColor.setFill;
    $.NSRectFill($.NSMakeRect(0, 0, pointSize, pointSize));

    const xform = $.NSAffineTransform.transform;
    xform.scaleBy(pointSize / 32.0);
    xform.concat;

    drawIcon(black);

    $.NSGraphicsContext.restoreGraphicsState;
    return rep.representationUsingTypeProperties($.NSBitmapImageFileTypePNG, $.NSDictionary.dictionary);
  }

  function bytesToData(byteArray) {
    const b64chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let b64 = "";
    for (let i = 0; i < byteArray.length; i += 3) {
      const b0 = byteArray[i];
      const b1 = i + 1 < byteArray.length ? byteArray[i + 1] : 0;
      const b2 = i + 2 < byteArray.length ? byteArray[i + 2] : 0;
      b64 += b64chars[b0 >> 2];
      b64 += b64chars[((b0 & 3) << 4) | (b1 >> 4)];
      b64 += i + 1 < byteArray.length ? b64chars[((b1 & 15) << 2) | (b2 >> 6)] : "=";
      b64 += i + 2 < byteArray.length ? b64chars[b2 & 63] : "=";
    }
    return $.NSData.alloc.initWithBase64EncodedStringOptions(b64, 0);
  }

  function appendBE32(buf, val) {
    buf.appendData(bytesToData([
      (val >>> 24) & 0xff,
      (val >>> 16) & 0xff,
      (val >>> 8) & 0xff,
      val & 0xff,
    ]));
  }

  function appendFourCC(buf, s) {
    buf.appendData(bytesToData([
      s.charCodeAt(0),
      s.charCodeAt(1),
      s.charCodeAt(2),
      s.charCodeAt(3),
    ]));
  }

  // Standard Apple ICNS PNG chunks (1x and 2x)
  const entries = [
    ["icp4", 16, 16],
    ["ic11", 32, 16],
    ["icp5", 32, 32],
    ["ic12", 64, 32],
    ["ic07", 128, 128],
    ["ic13", 256, 128],
    ["ic08", 256, 256],
    ["ic14", 512, 256],
    ["ic09", 512, 512],
    ["ic10", 1024, 512],
  ];

  const body = $.NSMutableData.data;
  for (const [fourcc, px, pt] of entries) {
    const png = renderPNGData(px, pt);
    const pngLen = Number(png.length);
    appendFourCC(body, fourcc);
    appendBE32(body, 8 + pngLen);
    body.appendData(png);
  }

  const icns = $.NSMutableData.data;
  const bodyLen = Number(body.length);
  appendFourCC(icns, "icns");
  appendBE32(icns, 8 + bodyLen);
  icns.appendData(body);
  icns.writeToFileAtomically(outIcns, true);

  console.log(`Wrote ${outIcns} (${Number(icns.length)} bytes)`);
}
