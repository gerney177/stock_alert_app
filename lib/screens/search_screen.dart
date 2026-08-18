import 'dart:async';
import 'package:flutter/material.dart';
import '../services/yahoo_service.dart';

class SearchScreen extends StatefulWidget {
  final ValueChanged<String> onAddStock;
  const SearchScreen({super.key, required this.onAddStock});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  int _requestId = 0;
  bool _loading = false;
  String? _error;
  List<Map<String, String>> _results = [];

  void _search(String text) {
    _debounce?.cancel();
    final id = ++_requestId;
    final query = text.trim();
    if (query.isEmpty) {
      setState(() {
        _loading = false;
        _error = null;
        _results = [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      try {
        final results = await YahooService.searchStocks(query);
        if (!mounted || id != _requestId) return;
        setState(() {
          _results = results;
          _loading = false;
        });
      } on MarketDataException catch (e) {
        if (!mounted || id != _requestId) return;
        setState(() {
          _results = [];
          _loading = false;
          _error = e.message;
        });
      } catch (_) {
        if (!mounted || id != _requestId) return;
        setState(() {
          _results = [];
          _loading = false;
          _error = 'Unable to load search results.';
        });
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
            title: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: _search,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                    hintText: 'Search by company name or ticker',
                    hintStyle: TextStyle(color: Colors.grey),
                    border: InputBorder.none))),
        body: Column(children: [
          if (_error != null)
            Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_error!,
                    style: const TextStyle(color: Colors.redAccent))),
          Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      itemCount: _results.length,
                      itemBuilder: (_, index) {
                        final item = _results[index];
                        final symbol = item['symbol'] ?? '';
                        return ListTile(
                            title: Text(symbol,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold)),
                            subtitle: Text(item['shortName'] ?? '',
                                style: const TextStyle(color: Colors.grey)),
                            trailing: IconButton(
                                icon: const Icon(Icons.add_circle,
                                    color: Colors.blueAccent),
                                onPressed: () {
                                  widget.onAddStock(symbol);
                                  Navigator.pop(context);
                                }));
                      })),
        ]),
      );
}
