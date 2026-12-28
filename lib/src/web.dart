import 'dart:js_interop';
import 'package:web/web.dart' as html;
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

class DisableWebContextMenu extends StatefulWidget {
  const DisableWebContextMenu({
    super.key,
    required this.child,
    this.identifier,
  });

  /// The identifier to use for the semantics node to find this element, defaults to `UniqueKey().toString()`.
  final String? identifier;

  /// The child widget for which the context menu should be disabled.
  final Widget child;

  @override
  State<DisableWebContextMenu> createState() => _DisableWebContextMenuState();
}

class _DisableWebContextMenuState extends State<DisableWebContextMenu> {
  html.MutationObserver? observer;
  final _identifier = UniqueKey();
  String get identifier => widget.identifier ?? _identifier.toString();

  @override
  void initState() {
    super.initState();
    SemanticsBinding.instance.ensureSemantics();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final element = findElement();
      if (element != null) {
        _disableContextMenu(element);
      }
    });
    addObserver();
  }

  String get _escapedIdentifier =>
      identifier.replaceAll(r'\', r'\\').replaceAll('"', r'\"');

  String get _selector => '[flt-semantics-identifier="$_escapedIdentifier"]';

  html.Element? findElement() => html.document
      .querySelector('flt-semantics-host')
      ?.querySelector(_selector);

  void _disableContextMenu(html.Element element) {
    if (element.getAttribute('oncontextmenu') != 'return false;') {
      element.setAttribute('oncontextmenu', 'return false;');
    }
  }

  void _disableIfMatches(html.Element element) {
    if (element.getAttribute('flt-semantics-identifier') == identifier) {
      _disableContextMenu(element);
      return;
    }
    if (element.childElementCount > 0) {
      final nested = element.querySelector(_selector);
      if (nested != null) {
        _disableContextMenu(nested);
      }
    }
  }

  void addObserver() {
    observer = html.MutationObserver((JSArray jsMutations, void _) {
      final mutations = jsMutations.dartify() as List<dynamic>;
      for (final mutation in mutations) {
        final m = mutation as html.MutationRecord;
        if (m.type == 'attributes' &&
            m.attributeName == 'flt-semantics-identifier') {
          if (m.target.nodeType == html.Node.ELEMENT_NODE) {
            final node = m.target as html.Element;
            if (node.getAttribute('flt-semantics-identifier') == identifier) {
              _disableContextMenu(node);
            }
          }
        } else if (m.type == 'childList') {
          final addedNodes = m.addedNodes;
          for (var i = 0; i < addedNodes.length; i++) {
            final node = addedNodes.item(i);
            if (node != null && node.nodeType == html.Node.ELEMENT_NODE) {
              _disableIfMatches(node as html.Element);
            }
          }
        }
      }
    }.toJS);

    observer!.observe(
      html.document,
      html.MutationObserverInit(
        childList: true,
        subtree: true,
        attributes: true,
        attributeFilter:
            (['flt-semantics-identifier'].jsify() as JSArray<JSString>),
      ),
    );
  }

  void removeObserver() {
    observer?.disconnect();
  }

  @override
  void dispose() {
    removeObserver();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: identifier,
      child: widget.child,
    );
  }
}
