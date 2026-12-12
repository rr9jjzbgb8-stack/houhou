<?php
$u=parse_url($_SERVER['REQUEST_URI'],PHP_URL_PATH);header('Content-Type: application/json');
file_put_contents(__DIR__.'/log.txt',$_SERVER['REQUEST_URI']."\n",FILE_APPEND);
if($u==='/v1/responses'){$b=json_decode(file_get_contents('php://input'),true);
  file_put_contents(__DIR__.'/last.json',json_encode($b,JSON_PRETTY_PRINT|JSON_UNESCAPED_UNICODE));
  $done=false;foreach($b['input'] as $it){if(($it['type']??'')==='function_call_output')$done=$it;}
  if(!$done){$q=end($b['input'])['content'];
    $call=preg_match('/trajet|aller|emm/i',$q)?['name'=>'preparer_trajet','arguments'=>json_encode(['destination'=>'Opéra Garnier','mode'=>'marche'])]:['name'=>'chercher_lieux','arguments'=>json_encode(['recherche'=>'pharmacie','minutes_max'=>preg_match('/minutes/',$q)?10:0,'mode'=>'marche','nombre'=>5])];
    echo json_encode(['output'=>[['type'=>'reasoning','id'=>'rs_1','encrypted_content'=>'xx','summary'=>[]],array_merge(['type'=>'function_call','id'=>'fc_1','call_id'=>'call_1'],$call)],'usage'=>['input_tokens'=>900,'output_tokens'=>40]]);}
  else{$o=json_decode($done['output'],true);
    echo json_encode(['output'=>[['type'=>'message','role'=>'assistant','content'=>[['type'=>'output_text','text'=>'Réponse IA : '.json_encode($o,JSON_UNESCAPED_UNICODE)]]]],'usage'=>['input_tokens'=>1200,'output_tokens'=>60]]);}
  exit;}
if(strpos($u,'/search/searchbox/v1/forward')===0){echo json_encode(['features'=>[
  ['geometry'=>['coordinates'=>[2.301,48.871]],'properties'=>['name'=>'Pharmacie A','address'=>'1 rue A','poi_category'=>['pharmacie']]],
  ['geometry'=>['coordinates'=>[2.40,48.90]],'properties'=>['name'=>'Pharmacie loin','address'=>'9 rue Z','poi_category'=>['pharmacie']]]]]);exit;}
if(strpos($u,'/isochrone/')===0){echo json_encode(['features'=>[['geometry'=>['type'=>'Polygon','coordinates'=>[[[2.29,48.86],[2.31,48.86],[2.31,48.88],[2.29,48.88],[2.29,48.86]]]]]]]);exit;}
if(strpos($u,'/directions/')===0){echo json_encode(['routes'=>[['duration'=>1140,'distance'=>2600]]]);exit;}
echo '{}';
