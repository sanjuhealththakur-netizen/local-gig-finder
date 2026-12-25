import React from 'react'; import {createRoot} from 'react-dom/client'; import {initializeApp} from 'firebase/app';
import {getAuth} from 'firebase/auth'; import {getFirestore} from 'firebase/firestore'; import './style.css';
const cfg={apiKey:import.meta.env.VITE_FIREBASE_API_KEY,authDomain:import.meta.env.VITE_FIREBASE_AUTH_DOMAIN,
projectId:import.meta.env.VITE_FIREBASE_PROJECT_ID,storageBucket:import.meta.env.VITE_FIREBASE_STORAGE_BUCKET,
messagingSenderId:import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID,appId:import.meta.env.VITE_FIREBASE_APP_ID};
const configured=!!cfg.apiKey && !!cfg.projectId;
if(configured){const app=initializeApp(cfg);getAuth(app);getFirestore(app);}
function App(){return <main><header><div><small>LOCAL GIG FINDER</small><h1>Admin Dashboard</h1><p>Manage your local services marketplace</p></div><span className=\"pill\">{configured?'Firebase configured':'Setup required'}</span></header>
<section className=\"cards\"><article><b>Workers</b><strong>—</strong><small>Registered providers</small></article><article><b>Pending verification</b><strong>—</strong><small>Review worker documents</small></article><article><b>Bookings</b><strong>—</strong><small>All service requests</small></article><article><b>Payments</b><strong>—</strong><small>Provider transactions</small></article></section>
<section className=\"panel\"><h2>Getting started</h2><ol><li>Configure Firebase values in <code>admin/.env</code>.</li><li>Deploy Firestore and Storage rules.</li><li>Grant admin custom claims from a trusted server environment.</li><li>Connect verified worker and booking collections to admin review tables.</li></ol><p className=\"warning\">This dashboard is a starter shell. It intentionally does not expose moderation or payment controls until server-side admin authorization and audit logging are configured.</p></section></main>}
createRoot(document.getElementById('root')!).render(<App/>);
