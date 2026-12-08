import React, { useEffect, useRef } from 'react';
import './ChatWindow.css';

function ChatWindow({ friend, messages, onSend }) {
  const [input, setInput] = React.useState('');
  const messagesEndRef = useRef(null);

  useEffect(() => {
    messagesEndRef.current?.scrollIntoView({ behavior: 'smooth' });
  }, [messages]);

  const handleSend = (e) => {
    e.preventDefault();
    if (input.trim()) {
      onSend(input);
      setInput('');
    }
  };

  return (
    <div className="chat-window-container">
      <div className="chat-header">
        <span role="img" aria-label="chat">💬</span>
        Chat con {friend.name}
      </div>
      <div className="chat-messages">
        {messages.map((msg, idx) => (
          <div
            key={idx}
            className={`chat-bubble ${msg.fromMe ? 'me' : 'friend'}`}
          >
            {msg.text}
            <div style={{fontSize:10, color:'#aaa', marginTop:4}}>{msg.time}</div>
          </div>
        ))}
        <div ref={messagesEndRef} />
      </div>
      <form className="chat-input-row" onSubmit={handleSend}>
        <input
          className="chat-input"
          type="text"
          value={input}
          onChange={e => setInput(e.target.value)}
          placeholder="Escribe un mensaje..."
        />
        <button className="chat-send-btn" type="submit">Enviar</button>
      </form>
    </div>
  );
}

export default ChatWindow;
