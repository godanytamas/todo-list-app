// Web push (FCM) service worker: háttérben érkező értesítések megjelenítése.
importScripts("https://www.gstatic.com/firebasejs/10.14.1/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.14.1/firebase-messaging-compat.js");

firebase.initializeApp({
  apiKey: "AIzaSyC-WaSGZsmV5rFW-d4G76Inu4AG2Jqc0xE",
  appId: "1:984875307436:web:2372e019af9070a555ea09",
  messagingSenderId: "984875307436",
  projectId: "todo-list-app-93be7",
  authDomain: "todo-list-app-93be7.firebaseapp.com",
  storageBucket: "todo-list-app-93be7.firebasestorage.app",
});

firebase.messaging();
