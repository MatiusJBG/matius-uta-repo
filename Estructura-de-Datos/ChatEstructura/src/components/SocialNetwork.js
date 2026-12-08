import React, { useState } from 'react';
import MessageList from './MessageList';
import ChatWindow from './ChatWindow';

function SocialNetwork() {
  const [friends] = useState([
    { id: 1, name: 'Ana' },
    { id: 2, name: 'Luis' },
    { id: 3, name: 'Carlos' }
  ]);
  const [chats, setChats] = useState(() => {
    try {
      const saved = localStorage.getItem('fi-chat-chats');
      return saved ? JSON.parse(saved) : {};
    } catch {
      return {};
    }
  });
  const [selectedFriend, setSelectedFriend] = useState(friends[0]);

  const handleSelectChat = (friend) => {
    setSelectedFriend(friend);
  };

  const handleSendChatMessage = (text) => {
    if (!selectedFriend || !text.trim()) return;
    setChats(prev => {
      const prevMsgs = prev[selectedFriend.id] || [];
      const newChats = {
        ...prev,
        [selectedFriend.id]: [
          ...prevMsgs,
          { text, fromMe: true, time: new Date().toLocaleTimeString(), read: true }
        ]
      };
      localStorage.setItem('fi-chat-chats', JSON.stringify(newChats));
      return newChats;
    });
  };

  return (
    <div style={{ display: 'flex', minHeight: '100vh', background: '#181a20', justifyContent: 'center', alignItems: 'center' }}>
      <div style={{ width: '100%', maxWidth: 900, display: 'flex', gap: 32, alignItems: 'flex-start', justifyContent: 'center' }}>
        <div style={{ width: 320 }}>
          <div className="brand-title" style={{ marginBottom: 24, fontSize: '2.5rem', color: '#4a90e2', textAlign: 'center', fontWeight: 700 }}>FI-CHAT</div>
          <MessageList chats={chats} friends={friends} onSelectChat={handleSelectChat} />
        </div>
        <div style={{ flex: 1, minWidth: 320 }}>
          {selectedFriend && (
            <ChatWindow
              friend={selectedFriend}
              messages={chats[selectedFriend.id] || []}
              onSend={handleSendChatMessage}
            />
          )}
        </div>
      </div>
    </div>
  );
}

export default SocialNetwork;
