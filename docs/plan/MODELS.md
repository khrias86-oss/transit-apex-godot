# 모형 제작 기준

- 도구: scripts/models/mesh_kit.gd. 본보기: scripts/models/rail_models.gd의 steam_loco(증기기관차). 이 밀도와 정확도가 기준이다.
- 단위는 미터, 앞은 -Z, 위는 +Y, 원점은 레일·지면·수면 높이의 가운데. 실물 치수를 지킨다.
- 재질은 하나를 함께 쓴다. 색과 성질은 paint(), livery(), glow(), lit_glass() 등으로 꼭짓점에 적는다. 새 재질이나 그림 파일을 만들지 않는다.
- 회사 색으로 바뀔 면은 livery(1), 보조색은 livery(2)로 칠한다. 밤에 켜지는 창은 lit_glass(), 등은 glow(색, 세기, true).
- 거리별 모형: lod 0(가까이) 차량 1.2만~4만, 큰 건물·배·비행기 1만~5만 삼각형. lod 1은 lod 0의 25% 이하, lod 2는 600개 이하. k.lod로 부품을 뺀다.
- 묶음 파일마다 static func names() 와 static func build(id, lod) -> MeshKit 을 둔다. ModelLib이 알아서 찾는다.
- 상자만 쌓지 않는다. 실루엣이 먼저다: extrude(단면), loft(여러 단면), lathe(회전체), tube(관)로 실제 형태를 만든다. 창은 안으로 들어가고, 모서리는 딴다.
- 실제 회사, 제품, 도시의 이름과 표지를 쓰지 않는다. 특정 실물을 그대로 베끼지 않는다.
- 확인: tools/ag/studio.sh <이름> "모형 이름들" side,front,back 0 과 night, 그리고 lod 1·2의 far. **찍은 그림을 반드시 직접 열어 보고** 어색한 곳(떠 있는 부품, 뚫린 면, 비율, 밋밋한 면)을 고친다. 두 번 이상 고친다.
- tests/unit/test_mesh_kit.gd가 뒤집힌 면과 삼각형 수를 검사한다.
- 총괄 채점: 실루엣과 비례 30, 세부와 재질 30, 시대·용도가 한눈에 읽힘 20, 거리별 모형과 규칙 20. 70점 미만은 반려.
