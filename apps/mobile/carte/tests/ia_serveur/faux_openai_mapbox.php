<?php
$u=parse_url($_SERVER['REQUEST_URI'],PHP_URL_PATH);header('Content-Type: application/json');
if(is_file(__DIR__.'/slow'))sleep(2);
if($u==='/v1/models'){ if(($_SERVER['HTTP_AUTHORIZATION']??'')==='Bearer sk-bonne-cle-0123456789abcdefghij'){echo '{"data":[]}';} else {http_response_code(401);echo '{}';} exit;}
if($u==='/v1/responses'){$b=json_decode(file_get_contents('php://input'),true);
  $outs=array_values(array_filter($b['input'],fn($i)=>($i['type']??'')==='function_call_output'));
  $q=''; foreach($b['input'] as $i) if(($i['role']??'')==='user') $q=$i['content'];
  if(count($outs)===0){echo json_encode(['output'=>[['type'=>'function_call','call_id'=>'c1','name'=>'chercher_lieux','arguments'=>json_encode(['recherche'=>'musée','minutes_max'=>0,'mode'=>'marche','nombre'=>3])]],'usage'=>['input_tokens'=>1000,'output_tokens'=>30]]);}
  elseif(count($outs)===1 && preg_match('/compar/',$q)){echo json_encode(['output'=>[['type'=>'function_call','call_id'=>'c2','name'=>'comparer_temps','arguments'=>json_encode(['numeros'=>[1,2],'mode'=>'marche'])]],'usage'=>['input_tokens'=>1500,'output_tokens'=>30]]);}
  else{echo json_encode(['output'=>[['type'=>'message','content'=>[['type'=>'output_text','text'=>'Hou hou ! '.end($outs)['output']]]]],'usage'=>['input_tokens'=>2000,'output_tokens'=>80]]);}
  exit;}
if(strpos($u,'/search/searchbox/v1/forward')===0){ if(strpos($_GET['access_token']??'','pk.bon')!==0){http_response_code(401);echo '{}';exit;}
  echo json_encode(['features'=>[['geometry'=>['coordinates'=>[2.301,48.871]],'properties'=>['name'=>'Musée A']],['geometry'=>['coordinates'=>[2.31,48.875]],'properties'=>['name'=>'Musée B']]]]);exit;}
if(strpos($u,'/directions-matrix/')===0){echo json_encode(['durations'=>[[0,180,720]]]);exit;}
echo '{}';
