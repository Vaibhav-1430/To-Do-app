/// MCP (Model Context Protocol) connector abstraction.
///
/// This models a future world where HoneyDo can talk to any MCP-compatible
/// tool server. It is intentionally a *framework*: the interfaces are real and
/// stable, and a placeholder implementation demonstrates the shape, but no
/// live MCP transport is assumed — the brief is explicit that not every tool
/// speaks MCP today. When a real server arrives, implement [McpConnector]
/// (e.g. over stdio or HTTP+SSE) and register it; nothing else changes.
library;

/// A tool exposed by an MCP server (name + JSON-schema-ish input spec).
class McpTool {
  final String name;
  final String description;
  final Map<String, dynamic> inputSchema;
  const McpTool({
    required this.name,
    required this.description,
    this.inputSchema = const {},
  });
}

/// Result of invoking an MCP tool.
class McpResult {
  final bool ok;
  final String content;
  final Map<String, dynamic> raw;
  const McpResult(this.ok, this.content, {this.raw = const {}});
  const McpResult.ok(this.content, {this.raw = const {}}) : ok = true;
  const McpResult.error(this.content)
      : ok = false,
        raw = const {};
}

/// The connector to a single MCP server.
abstract class McpConnector {
  String get serverId;
  String get serverName;

  /// Whether a live transport is available. Placeholders return false.
  bool get isAvailable;

  Future<void> initialize();
  Future<List<McpTool>> listTools();
  Future<McpResult> callTool(String name, Map<String, dynamic> arguments);
  Future<void> shutdown();
}

/// A ready-to-extend placeholder. It advertises the protocol shape and returns
/// a clear "not available" result, so the app can list MCP as a future
/// capability without pretending a server exists.
class PlaceholderMcpConnector implements McpConnector {
  @override
  final String serverId;
  @override
  final String serverName;
  final List<McpTool> _declaredTools;

  PlaceholderMcpConnector({
    this.serverId = 'placeholder',
    this.serverName = 'Example MCP Server',
    List<McpTool>? tools,
  }) : _declaredTools = tools ??
            const [
              McpTool(
                  name: 'echo',
                  description: 'Echoes input — demonstrates the tool shape.'),
            ];

  @override
  bool get isAvailable => false;

  @override
  Future<void> initialize() async {}

  @override
  Future<List<McpTool>> listTools() async => _declaredTools;

  @override
  Future<McpResult> callTool(
          String name, Map<String, dynamic> arguments) async =>
      const McpResult.error(
          'No live MCP server connected. This is a ready-to-implement '
          'placeholder.');

  @override
  Future<void> shutdown() async {}
}

/// Registry of MCP connectors — future servers register here.
class McpRegistry {
  final Map<String, McpConnector> _byId = {};

  void register(McpConnector connector) => _byId[connector.serverId] = connector;
  List<McpConnector> get all => List.unmodifiable(_byId.values);
  McpConnector? byId(String id) => _byId[id];
  List<McpConnector> get available =>
      _byId.values.where((c) => c.isAvailable).toList();
}
