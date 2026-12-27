// How host and guests find each other. Public MQTT brokers pass the two connection messages; both are used at once.
// The messages are encrypted with a key that only the invitation link holds.
export const BROKERS = ['wss://broker.emqx.io:8084/mqtt', 'wss://broker.hivemq.com:8884/mqtt'];
export const ICE = [];   // STUN/TURN for guests on another network, e.g. [{urls:'stun:stun.example.org:3478'}]
