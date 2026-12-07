import 'package:flutter/material.dart';
import 'package:re_highlight/languages/apache.dart';
import 'package:re_highlight/languages/bash.dart';
import 'package:re_highlight/languages/c.dart';
import 'package:re_highlight/languages/cpp.dart';
import 'package:re_highlight/languages/csharp.dart';
import 'package:re_highlight/languages/css.dart';
import 'package:re_highlight/languages/dart.dart';
import 'package:re_highlight/languages/diff.dart';
import 'package:re_highlight/languages/go.dart';
import 'package:re_highlight/languages/graphql.dart';
import 'package:re_highlight/languages/ini.dart';
import 'package:re_highlight/languages/java.dart';
import 'package:re_highlight/languages/javascript.dart';
import 'package:re_highlight/languages/json.dart';
import 'package:re_highlight/languages/kotlin.dart';
import 'package:re_highlight/languages/less.dart';
import 'package:re_highlight/languages/lua.dart';
import 'package:re_highlight/languages/makefile.dart';
import 'package:re_highlight/languages/markdown.dart';
import 'package:re_highlight/languages/objectivec.dart';
import 'package:re_highlight/languages/perl.dart';
import 'package:re_highlight/languages/php.dart';
import 'package:re_highlight/languages/plaintext.dart';
import 'package:re_highlight/languages/python.dart';
import 'package:re_highlight/languages/r.dart';
import 'package:re_highlight/languages/ruby.dart';
import 'package:re_highlight/languages/rust.dart';
import 'package:re_highlight/languages/scss.dart';
import 'package:re_highlight/languages/shell.dart';
import 'package:re_highlight/languages/sql.dart';
import 'package:re_highlight/languages/swift.dart';
import 'package:re_highlight/languages/typescript.dart';
import 'package:re_highlight/languages/wasm.dart';
import 'package:re_highlight/languages/xml.dart';
import 'package:re_highlight/languages/yaml.dart';
import 'package:re_highlight/re_highlight.dart';
import 'package:re_highlight/styles/github-dark.dart';
import 'package:re_highlight/styles/github.dart';

class CodeLanguageOption {
  final String id;
  final String label;
  final Mode mode;

  const CodeLanguageOption({
    required this.id,
    required this.label,
    required this.mode,
  });
}

abstract final class CodeLanguages {
  static const String defaultId = 'plaintext';

  static final List<CodeLanguageOption> options = [
    CodeLanguageOption(
      id: 'plaintext',
      label: 'Plain text',
      mode: langPlaintext,
    ),
    CodeLanguageOption(id: 'apache', label: 'Apache', mode: langApache),
    CodeLanguageOption(id: 'bash', label: 'Bash', mode: langBash),
    CodeLanguageOption(id: 'c', label: 'C', mode: langC),
    CodeLanguageOption(id: 'cpp', label: 'C++', mode: langCpp),
    CodeLanguageOption(id: 'csharp', label: 'C#', mode: langCsharp),
    CodeLanguageOption(id: 'css', label: 'CSS', mode: langCss),
    CodeLanguageOption(id: 'dart', label: 'Dart', mode: langDart),
    CodeLanguageOption(id: 'diff', label: 'Diff', mode: langDiff),
    CodeLanguageOption(id: 'go', label: 'Go', mode: langGo),
    CodeLanguageOption(id: 'graphql', label: 'GraphQL', mode: langGraphql),
    CodeLanguageOption(id: 'ini', label: 'INI', mode: langIni),
    CodeLanguageOption(id: 'java', label: 'Java', mode: langJava),
    CodeLanguageOption(
      id: 'javascript',
      label: 'JavaScript',
      mode: langJavascript,
    ),
    CodeLanguageOption(id: 'json', label: 'JSON', mode: langJson),
    CodeLanguageOption(id: 'kotlin', label: 'Kotlin', mode: langKotlin),
    CodeLanguageOption(id: 'less', label: 'Less', mode: langLess),
    CodeLanguageOption(id: 'lua', label: 'Lua', mode: langLua),
    CodeLanguageOption(id: 'makefile', label: 'Makefile', mode: langMakefile),
    CodeLanguageOption(id: 'markdown', label: 'Markdown', mode: langMarkdown),
    CodeLanguageOption(
      id: 'objectivec',
      label: 'Objective-C',
      mode: langObjectivec,
    ),
    CodeLanguageOption(id: 'perl', label: 'Perl', mode: langPerl),
    CodeLanguageOption(id: 'php', label: 'PHP', mode: langPhp),
    CodeLanguageOption(id: 'python', label: 'Python', mode: langPython),
    CodeLanguageOption(id: 'r', label: 'R', mode: langR),
    CodeLanguageOption(id: 'ruby', label: 'Ruby', mode: langRuby),
    CodeLanguageOption(id: 'rust', label: 'Rust', mode: langRust),
    CodeLanguageOption(id: 'scss', label: 'SCSS', mode: langScss),
    CodeLanguageOption(id: 'shell', label: 'Shell', mode: langShell),
    CodeLanguageOption(id: 'sql', label: 'SQL', mode: langSql),
    CodeLanguageOption(id: 'swift', label: 'Swift', mode: langSwift),
    CodeLanguageOption(
      id: 'typescript',
      label: 'TypeScript',
      mode: langTypescript,
    ),
    CodeLanguageOption(id: 'wasm', label: 'WebAssembly', mode: langWasm),
    CodeLanguageOption(id: 'xml', label: 'XML / HTML', mode: langXml),
    CodeLanguageOption(id: 'yaml', label: 'YAML', mode: langYaml),
  ];

  static final Map<String, CodeLanguageOption> _byId = {
    for (final opt in options) opt.id: opt,
  };

  static final Highlight _highlight = _createHighlight();

  static final Map<String, TextStyle> _lightTheme = _withoutRoot(githubTheme);
  static final Map<String, TextStyle> _darkTheme = _withoutRoot(
    githubDarkTheme,
  );

  static Highlight _createHighlight() {
    final instance = Highlight();
    instance.registerLanguages({for (final opt in options) opt.id: opt.mode});
    return instance;
  }

  static Map<String, TextStyle> _withoutRoot(Map<String, TextStyle> source) {
    return Map<String, TextStyle>.unmodifiable({
      for (final entry in source.entries)
        if (entry.key != 'root') entry.key: entry.value,
    });
  }

  static String normalize(String? languageId) {
    final trimmed = (languageId ?? '').trim().toLowerCase();
    if (_byId.containsKey(trimmed)) return trimmed;
    return defaultId;
  }

  static String labelFor(String? languageId) {
    return _byId[normalize(languageId)]?.label ?? 'Plain text';
  }

  static TextSpan? highlightToSpan({
    required String code,
    required String languageId,
    required Brightness brightness,
    TextStyle? baseStyle,
  }) {
    final normalized = normalize(languageId);
    if (code.isEmpty || normalized == defaultId) {
      return null;
    }
    final result = _highlight.highlight(code: code, language: normalized);
    final themeMap = brightness == Brightness.dark ? _darkTheme : _lightTheme;
    final renderer = TextSpanRenderer(baseStyle, themeMap);
    result.render(renderer);
    return renderer.span;
  }
}
