import pathlib,subprocess
root=pathlib.Path('demo-output')
parts=root/'parts'; parts.mkdir(exist_ok=True)
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
bold='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
scenes=[
('inicio','Coti·dia','Um espaço para aprender,\nproduzir e crescer,\num dia de cada vez.','Estudo de todo dia',7),
('biblioteca','Sua biblioteca','Livros, artigos, cursos e práticas.\nOrganize tudo em um só lugar.','APRENDIZAGEM',5.5),
('filtros','Encontre o que importa','Filtre vários tipos e estados\npara encontrar seus materiais.','ORGANIZAÇÃO',5),
('colecoes','Trilhas e coleções','Reúna materiais de uma disciplina,\nprojeto ou trilha de estudo.','COLABORE COM SEU FUTURO',5),
('producoes','Minhas produções','Acompanhe o que você está criando:\nartigos, cursos e projetos.','PRODUÇÃO PESSOAL',5.5),
('anotacoes','Seu caderno','Registre ideias em Markdown\ne organize por tópicos.','CONHECIMENTO',5.5),
('cartoes','Cartões de aprendizagem','Guarde perguntas e respostas\npara revisar o que aprendeu.','MEMÓRIA ATIVA',5),
('revisao','Revisão espaçada','Recupere o conhecimento\num cartão de cada vez.','REVISÃO',5),
('progresso','Construa constância','Acompanhe metas, hábitos\ne seu histórico de estudo.','CRESCIMENTO',6),
('backup','Seus dados, suas escolhas','Exporte registros e faça backups.\nSem depender de um servidor.','PORTABILIDADE',5),
('sobre','Livre, offline e privado','Sem conta, anúncios ou rastreamento.\n\nCoti·dia para Android.','SOFTWARE LIVRE',7)]
lst=[]
for n,(shot,title,body,kicker,duration) in enumerate(scenes):
    if shot in {'filtros', 'backup', 'sobre'} and not (root/'screenshots'/f'{shot}.png').is_file():
        print('Captura opcional ausente:', shot, flush=True)
        continue
    for suffix,value in [('title',title),('body',body),('kicker',kicker)]:
        (parts/f'{suffix}{n}.txt').write_text(value,encoding='utf-8')
    out=parts/f'{n:02}.mp4'
    text=lambda suffix,style: f'drawtext=fontfile={bold if suffix!="body" else font}:textfile={parts/f"{suffix}{n}.txt"}:{style}'
    vf=','.join(['scale=432:960:flags=lanczos','pad=1920:1080:154:60:color=0x112536','drawbox=x=700:y=125:w=5:h=830:color=0x35c2cb:t=fill',
         text('kicker','fontcolor=0x8edbde:fontsize=25:x=780:y=205'),
         text('title','fontcolor=0xf7fbff:fontsize=57:x=780:y=320'),
         text('body','fontcolor=0xdce8f3:fontsize=34:line_spacing=21:x=780:y=444'),
         f'drawtext=fontfile={font}:text=Coti·dia   |   Android:fontcolor=0x8edbde:fontsize=22:x=780:y=940',
         'setsar=1','format=yuv420p'])
    subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-loop','1','-framerate','24','-i',str(root/'screenshots'/f'{shot}.png'),'-vf',vf,'-t',str(duration),'-c:v','libx264','-preset','veryfast','-crf','20','-threads','4',str(out)],check=True)
    lst.append(f"file '{out.name}'")
    print(f'{n+1}/{len(scenes)} {shot}',flush=True)
(parts/'concat.txt').write_text('\n'.join(lst)+'\n')
subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-f','concat','-safe','0','-i',str(parts/'concat.txt'),'-c','copy','-movflags','+faststart',str(root/'cotidia-demo.mp4')],check=True)
