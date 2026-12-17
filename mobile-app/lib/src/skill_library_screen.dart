import 'package:flutter/material.dart';

class BuiltInSkill {
  const BuiltInSkill({required this.id, required this.domain, required this.name, required this.description, required this.lock});
  final String id, domain, name, description, lock;
}

class SkillLibraryScreen extends StatefulWidget {
  const SkillLibraryScreen({super.key});
  @override
  State<SkillLibraryScreen> createState() => _SkillLibraryScreenState();
}

class _SkillLibraryScreenState extends State<SkillLibraryScreen> {
  final _search = TextEditingController();
  String _domain = 'All';
  late final List<BuiltInSkill> _skills = _buildSkills();

  static const _targets = <String, List<String>>{
    'GUI': ['health bar','resource meter','inventory grid','hotbar','quest tracker','dialog panel','settings menu','pause menu','notification toast','interaction prompt','shop interface','team roster','map legend','progress tracker','mobile navigation bar'],
    'ANIMATING': ['idle cycle','walk cycle','run cycle','jump sequence','landing recovery','turn-in-place','emote gesture','tool equip','tool unequip','interaction reach','climb cycle','swim cycle','victory pose','transition blend','custom R15 pose'],
    'MODELING': ['low-poly prop','environment module','platform tile','door assembly','stair module','barrier segment','decorative column','crate asset','vehicle shell','tree asset','rock formation','interior furnishing','modular wall','pickup collectible','character accessory'],
    'SCRIPTING': ['player data service','round state machine','checkpoint system','quest service','inventory service','interaction controller','save schema','settings service','spawn coordinator','matchmaking interface','leaderboard adapter','dialogue controller','collection service','client notification bus','server validation module'],
  };
  static const _prefix = {'GUI':'GUI','ANIMATING':'ANIM','MODELING':'MOD','SCRIPTING':'SCR'};
  static const _actions = <String, List<String>>{
    'GUI':['Design','Build','Make responsive','Add accessibility','Theme','Animate','Bind data','Add validation','Optimize','Localize','Add interaction','Test','Document','Refactor','Review'],
    'ANIMATING':['Plan','Block','Refine','Mirror','Loop','Retarget','Blend','Add root motion','Bake','Optimize','Validate','Preview','Export','Compare','Document'],
    'MODELING':['Plan','Create','Extrude','Inset','Bevel','Mirror','Optimize','Unwrap','Assign materials','Set pivot','Generate collision','Validate scale','Preview','Export','Document'],
    'SCRIPTING':['Plan','Scaffold','Implement','Validate inputs','Add state machine','Add persistence','Add events','Add tests','Optimize','Secure','Refactor','Document API','Review errors','Integrate','Audit'],
  };

  List<BuiltInSkill> _buildSkills() {
    final result = <BuiltInSkill>[];
    for (final domain in _targets.keys) {
      final targets = _targets[domain]!;
      final actions = _actions[domain]!;
      for (var a = 0; a < actions.length; a++) {
        for (var t = 0; t < targets.length; t++) {
          final ordinal = a * targets.length + t + 1;
          final id = '\${_prefix[domain]}-\${ordinal.toString().padLeft(3, '0')}';
          final name = '\${actions[a]} \${targets[t]}';
          result.add(BuiltInSkill(id: id, domain: domain, name: name,
            description: _describe(domain, actions[a], targets[t]), lock: 'DOMAIN:$domain'));
        }
      }
    }
    return result;
  }

  String _describe(String domain, String action, String target) {
    switch (domain) {
      case 'GUI': return '$action the $target with responsive touch layouts, accessibility states and validation.';
      case 'ANIMATING': return '$action the $target with rig-aware poses, timing, interpolation and preview checks.';
      case 'MODELING': return '$action the $target with dimensions, topology budgets, pivots and export validation.';
      default: return '$action the $target with typed Luau contracts, server/client boundaries, validation and tests.';
    }
  }

  List<BuiltInSkill> get _filtered {
    final query = _search.text.trim().toLowerCase();
    return _skills.where((s) =>
      (_domain == 'All' || s.domain == _domain) &&
      (query.isEmpty || s.id.toLowerCase().contains(query) || s.name.toLowerCase().contains(query) || s.description.toLowerCase().contains(query))
    ).toList(growable: false);
  }

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final visible = _filtered;
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16,12,16,8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Skill library', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('\${_skills.length} built-in skills · \${visible.length} shown · mobile proposal mode', style: const TextStyle(color: Colors.white54,fontSize:11)),
        const SizedBox(height: 12),
        TextField(controller:_search,onChanged:(_)=>setState((){}),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search skill name, ID or purpose',border:OutlineInputBorder())),
        const SizedBox(height: 8),
        SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
          for(final domain in ['All','GUI','ANIMATING','MODELING','SCRIPTING'])
            Padding(padding:const EdgeInsets.only(right:7),child:ChoiceChip(label:Text(domain),selected:_domain==domain,onSelected:(_)=>setState(()=>_domain=domain))),
        ])),
      ])),
      Expanded(child: visible.isEmpty ? const Center(child:Text('No matching skills.')) : ListView.builder(
        itemCount:visible.length,padding:const EdgeInsets.fromLTRB(16,0,16,20),
        itemBuilder:(context,index){
          final skill=visible[index];
          return Card(margin:const EdgeInsets.only(bottom:8),child:ExpansionTile(
            leading:const Icon(Icons.auto_awesome,color:Color(0xFF9DB9FF)),
            title:Text(skill.name,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w700)),
            subtitle:Text('\${skill.id} · \${skill.domain}',style:const TextStyle(fontSize:10,color:Colors.white54)),
            childrenPadding:const EdgeInsets.fromLTRB(16,0,16,14),
            children:[
              Align(alignment:Alignment.centerLeft,child:Text(skill.description,style:const TextStyle(fontSize:11,height:1.5))),
              const SizedBox(height:8),
              Align(alignment:Alignment.centerLeft,child:Text('Required lock: \${skill.lock}',style:const TextStyle(fontSize:10,color:Colors.amber))),
              const SizedBox(height:8),
              const Align(alignment:Alignment.centerLeft,child:Text('Mobile creates a proposal only. Applying changes requires validation, approval and an authorized bridge.',style:TextStyle(fontSize:10,color:Colors.white54))),
            ],
          ));
        },
      )),
    ]);
  }
}
