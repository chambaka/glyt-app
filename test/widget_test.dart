import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golyt/theme.dart';

void main() {
  test('GoLyt brand colours match the logo', () {
    expect(GoLyt.navy, const Color(0xFF071C37));
    expect(GoLyt.blue, const Color(0xFF638DB5));
    expect(GoLyt.background, const Color(0xFFF7FAFC));
    expect(GoLyt.white, const Color(0xFFFFFFFF));
  });
}
