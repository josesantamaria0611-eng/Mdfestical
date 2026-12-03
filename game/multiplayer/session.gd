extends Node

const PORT := 24630
const MAX_CLIENTS := 7

func host(port: int) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_server(port, MAX_CLIENTS)
	if result == OK:
		multiplayer.multiplayer_peer = peer
	return result

func join(address: String, port: int) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_client(address, port)
	if result == OK:
		multiplayer.multiplayer_peer = peer
	return result

func stop() -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
