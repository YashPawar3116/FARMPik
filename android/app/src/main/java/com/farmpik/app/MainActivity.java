package com.farmpik.app;

import android.Manifest;
import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.speech.RecognizerIntent;
import android.speech.tts.TextToSpeech;
import android.speech.tts.Voice;
import android.speech.tts.UtteranceProgressListener;
import android.webkit.*;
import android.view.View;
import android.widget.FrameLayout;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.platform.PlatformView;
import io.flutter.plugin.platform.PlatformViewFactory;
import io.flutter.plugin.common.StandardMessageCodec;
import io.flutter.plugin.common.MethodChannel;
import android.content.Context;
import java.util.Map;
import org.json.JSONObject;
import java.util.ArrayList;
import java.util.Locale;

public class MainActivity extends FlutterActivity {
    private Uri trusted;
    private MethodChannel languageChannel;
    private WebView web;
    private TextToSpeech tts;
    private boolean ttsReady=false;
    private String pendingLanguage="en";
    private GeolocationPermissions.Callback geo;
    private String geoOrigin;
    private PermissionRequest camera;
    private ValueCallback<Uri[]> fileCallback;
    private volatile int utteranceCounter=0;
    private volatile String ttsGeneration="";
    private boolean destroyed=false;

    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        languageChannel=new MethodChannel(engine.getDartExecutor().getBinaryMessenger(),"farmpik/language");
        languageChannel.setMethodCallHandler((call,result)->{
            if("get".equals(call.method)){result.success(getPreferences(MODE_PRIVATE).getString("language","en"));}
            else if("set".equals(call.method)){String lang="mr".equals(call.arguments)?"mr":"en";getPreferences(MODE_PRIVATE).edit().putString("language",lang).apply();result.success(null);}
            else result.notImplemented();
        });
        engine.getPlatformViewsController().getRegistry().registerViewFactory("farmpik/workspace",
            new PlatformViewFactory(StandardMessageCodec.INSTANCE) {
                @Override public PlatformView create(Context context, int viewId, Object arguments) {
                    Map<?,?> args=(Map<?,?>) arguments;
                    Uri uri=Uri.parse(String.valueOf(args.get("url")));
                    if(!"https".equals(uri.getScheme())||uri.getHost()==null||uri.getUserInfo()!=null)
                        throw new IllegalArgumentException("FARMPik requires a valid HTTPS backend URL.");
                    disposeWorkspace();
                    trusted=uri;
                    buildWorkspace(context,uri);
                    final WebView own=web;
                    return new PlatformView() {
                        @Override public View getView(){return own;}
                        @Override public void dispose(){if(web==own)disposeWorkspace();}
                    };
                }
            });
    }
    @Override public void onCreate(Bundle state){
        super.onCreate(state);
        tts=new TextToSpeech(this,status->{ttsReady=status==TextToSpeech.SUCCESS;if(ttsReady&&tts!=null)tts.setOnUtteranceProgressListener(new UtteranceProgressListener(){
            @Override public void onStart(String id){}
            @Override public void onDone(String id){if(id.equals("fp-"+utteranceCounter))emit("ttsDone",ttsGeneration);}
            @Override public void onError(String id){if(id.equals("fp-"+utteranceCounter))emit("ttsError",ttsGeneration);}
        });});
    }
    private void buildWorkspace(Context context, Uri uri){
        web=new WebView(context);
        web.setBackgroundColor(Color.rgb(253,250,243));
        WebSettings settings=web.getSettings();
        settings.setJavaScriptEnabled(true);settings.setDomStorageEnabled(true);settings.setGeolocationEnabled(true);
        // The trusted local app plays cloud-generated WAV responses asynchronously.
        settings.setMediaPlaybackRequiresUserGesture(false);
        settings.setAllowFileAccess(false);settings.setAllowContentAccess(true);settings.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        web.setWebViewClient(new WebViewClient(){
            @Override public void onReceivedSslError(WebView view, SslErrorHandler handler, android.net.http.SslError error){handler.cancel();}
            @Override public boolean shouldOverrideUrlLoading(WebView v,WebResourceRequest r){
                Uri u=r.getUrl();
                if(trustedOrigin(u))return false;
                if(!r.isForMainFrame())return true;
                if("https".equals(u.getScheme())){try{startActivity(new Intent(Intent.ACTION_VIEW,u));}catch(Exception ignored){} }
                return true;
            }
        });
        web.setWebChromeClient(new WebChromeClient(){
            @Override public void onGeolocationPermissionsShowPrompt(String origin,GeolocationPermissions.Callback cb){
                if(!trustedOrigin(Uri.parse(origin))){cb.invoke(origin,false,false);return;}
                if(checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION)==PackageManager.PERMISSION_GRANTED||checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION)==PackageManager.PERMISSION_GRANTED){cb.invoke(origin,true,false);}
                else{geo=cb;geoOrigin=origin;requestPermissions(new String[]{Manifest.permission.ACCESS_FINE_LOCATION,Manifest.permission.ACCESS_COARSE_LOCATION},12);}
            }
            @Override public void onPermissionRequest(PermissionRequest req){
                runOnUiThread(()->{
                    if(!trustedOrigin(req.getOrigin())){req.deny();return;}
                    boolean video=false;for(String r:req.getResources())if(PermissionRequest.RESOURCE_VIDEO_CAPTURE.equals(r))video=true;
                    if(!video){req.deny();return;}
                    if(checkSelfPermission(Manifest.permission.CAMERA)==PackageManager.PERMISSION_GRANTED){req.grant(new String[]{PermissionRequest.RESOURCE_VIDEO_CAPTURE});}
                    else{camera=req;requestPermissions(new String[]{Manifest.permission.CAMERA},13);}
                });
            }
            @Override public void onPermissionRequestCanceled(PermissionRequest req){if(camera==req)camera=null;}
            @Override public boolean onShowFileChooser(WebView view, ValueCallback<Uri[]> callback, FileChooserParams params){
                if(fileCallback!=null){fileCallback.onReceiveValue(null);fileCallback=null;}
                if(view.getUrl()==null||!trustedOrigin(Uri.parse(view.getUrl()))){callback.onReceiveValue(null);return true;}
                fileCallback=callback;
                try{startActivityForResult(params.createIntent(),21);}catch(Exception e){fileCallback.onReceiveValue(null);fileCallback=null;}
                return true;
            }
            @Override public boolean onCreateWindow(WebView view, boolean dialog, boolean gesture, android.os.Message resultMsg){return false;}
        });
        web.addJavascriptInterface(new VoiceBridge(),"FarmVoice");
        web.loadUrl(uri.toString());
    }
    private boolean trustedOrigin(Uri u){
        return trusted!=null&&u!=null&&"https".equals(u.getScheme())&&
          trusted.getHost().equalsIgnoreCase(u.getHost())&&
          (trusted.getPort()==-1?443:trusted.getPort())==(u.getPort()==-1?443:u.getPort());
    }
    private void emit(String type,String val){if(destroyed)return;runOnUiThread(()->{if(web!=null&&!destroyed)web.evaluateJavascript("window.farmpikNative && window.farmpikNative("+JSONObject.quote(type)+","+JSONObject.quote(val)+")",null);});}
    private class VoiceBridge {
        @JavascriptInterface public void setLanguage(String value){runOnUiThread(()->{
            if(web==null||!trustedOrigin(Uri.parse(web.getUrl()==null?"":web.getUrl())))return;
            String lang="mr".equals(value)?"mr":"en";
            getPreferences(MODE_PRIVATE).edit().putString("language",lang).apply();
            if(languageChannel!=null)languageChannel.invokeMethod("changed",lang);
        });}
        @JavascriptInterface public void openExternal(String value){runOnUiThread(()->{
            if(web==null||!trustedOrigin(Uri.parse(web.getUrl()==null?"":web.getUrl())))return;
            try{Uri u=Uri.parse(value);if("https".equals(u.getScheme())&&u.getHost()!=null)
                startActivity(new Intent(Intent.ACTION_VIEW,u));}catch(Exception ignored){}
        });}
        @JavascriptInterface public void listen(String lang){runOnUiThread(()->{
            if(web==null||!trustedOrigin(Uri.parse(web.getUrl()==null?"":web.getUrl())))return;
            pendingLanguage="mr".equals(lang)?"mr":"en";
            if(checkSelfPermission(Manifest.permission.RECORD_AUDIO)!=PackageManager.PERMISSION_GRANTED)requestPermissions(new String[]{Manifest.permission.RECORD_AUDIO},11);
            else startListening();
        });}
        // Android TTS exposes no portable gender property. Use only explicitly female-labelled
        // or known female named voices in the requested language; never default to male.
        @JavascriptInterface public void speakFemale(String text,String lang,String generation){runOnUiThread(()->{
            if(web==null||!trustedOrigin(Uri.parse(web.getUrl()==null?"":web.getUrl())))return;
            ttsGeneration=generation;
            if(!ttsReady||tts==null||tts.getVoices()==null){emit("ttsError",generation);return;}
            String wanted="mr".equals(lang)?"mr":"en";
            Voice chosen=null;int best=-1;
            for(Voice v:tts.getVoices()){
                if(!wanted.equals(v.getLocale().getLanguage()))continue;
                String voiceName=v.getName().toLowerCase(Locale.ROOT);
                if(!voiceName.matches(".*\\b(female|woman|aarohi|neerja|heera|samantha|zira|susan|serena|karen|veena|raveena)\\b.*"))continue;
                if(v.getFeatures()!=null&&v.getFeatures().contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED))continue;
                int score=("IN".equals(v.getLocale().getCountry())?4:0)+(v.isNetworkConnectionRequired()?0:2);
                if(score>best){chosen=v;best=score;}
            }
            if(chosen==null||tts.setVoice(chosen)==TextToSpeech.ERROR){emit("ttsError",generation);return;}
            tts.setSpeechRate(.93f);tts.setPitch(1.0f);
            String id="fp-"+(++utteranceCounter);
            if(tts.speak(text,TextToSpeech.QUEUE_FLUSH,null,id)==TextToSpeech.ERROR)emit("ttsError",generation);
        });}
        @JavascriptInterface public void stopSpeaking(){runOnUiThread(()->{utteranceCounter++;ttsGeneration="";if(tts!=null)tts.stop();});}
    }
    private void startListening(){
        if(web==null)return;
        if(tts!=null)tts.stop();
        Intent i=new Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH);
        i.putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL,RecognizerIntent.LANGUAGE_MODEL_FREE_FORM);
        i.putExtra(RecognizerIntent.EXTRA_LANGUAGE,"mr".equals(pendingLanguage)?"mr-IN":"en-IN");
        i.putExtra(RecognizerIntent.EXTRA_MAX_RESULTS,1);
        try{startActivityForResult(i,20);}catch(Exception e){emit("speechError","Speech recognition service is not installed. Please type.");}
    }
    @Override public void onActivityResult(int req,int result,Intent data){super.onActivityResult(req,result,data);
        if(req==21&&fileCallback!=null){fileCallback.onReceiveValue(WebChromeClient.FileChooserParams.parseResult(result,data));fileCallback=null;return;}
        if(req==20){if(result==RESULT_OK&&data!=null){ArrayList<String> r=data.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS);if(r!=null&&!r.isEmpty()){emit("speech",r.get(0));return;}}
            emit("speechError","");}
    }
    @Override public void onRequestPermissionsResult(int req,String[] permissions,int[] grants){super.onRequestPermissionsResult(req,permissions,grants);
        boolean allowed=grants.length>0&&grants[0]==PackageManager.PERMISSION_GRANTED;
        if(req==11){if(allowed)startListening();else emit("speechError","Microphone permission denied.");}
        if(req==12&&geo!=null){geo.invoke(geoOrigin,checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION)==PackageManager.PERMISSION_GRANTED||checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION)==PackageManager.PERMISSION_GRANTED,false);geo=null;}
        if(req==13&&camera!=null){if(allowed)camera.grant(new String[]{PermissionRequest.RESOURCE_VIDEO_CAPTURE});else camera.deny();camera=null;}
    }
    private void disposeWorkspace(){
        utteranceCounter++;ttsGeneration="";
        if(tts!=null)tts.stop();
        if(fileCallback!=null){fileCallback.onReceiveValue(null);fileCallback=null;}
        if(geo!=null){geo.invoke(geoOrigin,false,false);geo=null;}
        if(camera!=null){camera.deny();camera=null;}
        if(web!=null){web.removeJavascriptInterface("FarmVoice");web.stopLoading();web.onPause();web.destroy();web=null;}
        trusted=null;
    }
    @Override public void onDestroy(){destroyed=true;disposeWorkspace();if(tts!=null)tts.shutdown();super.onDestroy();}
}
