import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'models.dart';

const ink = Color(0xFF142B4A);
const muted = Color(0xFF718096);

class HomeScreen extends StatefulWidget {
  final Set<String> saved;
  final void Function(String) onSave;
  const HomeScreen({super.key, required this.saved, required this.onSave});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}
class _HomeScreenState extends State<HomeScreen> {
  String category = 'All', query = '';
  @override
  Widget build(BuildContext context) {
    final jobs = demoJobs.where((j) => (category == 'All' || j.category == category) && ('${j.title} ${j.organization} ${j.category}'.toLowerCase().contains(query.toLowerCase()))).toList();
    return CustomScrollView(slivers: [
      SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20,18,20,8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width:42,height:42,decoration:BoxDecoration(color:ink,borderRadius:BorderRadius.circular(14)),child:const Icon(Icons.account_balance,color:Colors.white)),
          const SizedBox(width:12),
          const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('SARKARI JOBS',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:1.1,color:ink)),Text('Your career, your next opportunity',style:TextStyle(fontSize:11,color:muted))])),
          IconButton(onPressed:()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Notifications will be enabled in a future update.'))),icon:const Icon(Icons.notifications_outlined,color:ink)),
        ]),
        const SizedBox(height:22),
        const Text('Find your next',style:TextStyle(fontSize:27,fontWeight:FontWeight.w800,color:ink)),
        const Text('government opportunity',style:TextStyle(fontSize:27,fontWeight:FontWeight.w800,color:ink)),
        const SizedBox(height:15),
        TextField(onChanged:(v)=>setState(()=>query=v),decoration:InputDecoration(hintText:'Search jobs, departments, exams...',prefixIcon:const Icon(Icons.search),filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none))),
        const SizedBox(height:16),
        Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF142B4A),Color(0xFF285B88)]),borderRadius:BorderRadius.circular(20)),child:const Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Stay ahead of deadlines',style:TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.bold)),SizedBox(height:5),Text('Track vacancies, results and important notices in one place.',style:TextStyle(color:Colors.white70,fontSize:12))])),Icon(Icons.event_available,size:42,color:Colors.white)])),
        const SizedBox(height:22),
        const Text('Explore categories',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold,color:ink)),
        const SizedBox(height:10),
        SizedBox(height:40,child:ListView(scrollDirection:Axis.horizontal,children:categories.map((c)=>Padding(padding:const EdgeInsets.only(right:8),child:ChoiceChip(label:Text(c),selected:category==c,onSelected:(_)=>setState(()=>category=c),selectedColor:ink,labelStyle:TextStyle(color:category==c?Colors.white:ink,fontWeight:FontWeight.w600),backgroundColor:Colors.white,side:BorderSide.none))).toList())),
        const SizedBox(height:20),
        Row(children:[const Expanded(child:Text('Latest opportunities',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:ink))),Text('${jobs.length} found',style:const TextStyle(color:muted,fontSize:12))]),
        const SizedBox(height:10),
      ]))),
      if(jobs.isEmpty) const SliverToBoxAdapter(child:Padding(padding:EdgeInsets.all(24),child:Text('No matching jobs. Try another search.'))),
      SliverPadding(padding:const EdgeInsets.fromLTRB(20,0,20,24),sliver:SliverList(delegate:SliverChildBuilderDelegate((context,i)=>JobCard(job:jobs[i],saved:widget.saved.contains(jobs[i].id),onSave:()=>widget.onSave(jobs[i].id)),childCount:jobs.length))),
    ]);
  }
}

class JobCard extends StatelessWidget {
  final Job job; final bool saved; final VoidCallback onSave;
  const JobCard({super.key,required this.job,required this.saved,required this.onSave});
  @override
  Widget build(BuildContext context)=>Card(margin:const EdgeInsets.only(bottom:12),elevation:0,color:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18),side:const BorderSide(color:Color(0xFFE8EDF4))),child:InkWell(borderRadius:BorderRadius.circular(18),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>JobDetailsScreen(job:job,saved:saved,onSave:onSave))),child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Container(width:42,height:42,decoration:BoxDecoration(color:const Color(0xFFEAF0F8),borderRadius:BorderRadius.circular(12)),child:const Icon(Icons.account_balance_outlined,color:ink)),const SizedBox(width:11),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(job.organization,style:const TextStyle(fontSize:11,color:muted)),Text(job.category,style:const TextStyle(fontSize:12,color:ink,fontWeight:FontWeight.bold))])),IconButton(onPressed:onSave,icon:Icon(saved?Icons.bookmark:Icons.bookmark_border,color:ink))]),
    const SizedBox(height:12),Text(job.title,style:const TextStyle(fontSize:16,color:ink,fontWeight:FontWeight.bold)),const SizedBox(height:12),
    Wrap(spacing:14,runSpacing:8,children:[_meta(Icons.school_outlined,job.qualification),_meta(Icons.location_on_outlined,job.location),_meta(Icons.calendar_today_outlined,job.lastDate)]),
    const SizedBox(height:12),const Divider(height:1,color:Color(0xFFE8EDF4)),const SizedBox(height:10),
    const Row(children:[Text('VIEW DETAILS',style:TextStyle(color:Color(0xFF245A8A),fontWeight:FontWeight.w800,fontSize:11)),Spacer(),Icon(Icons.arrow_forward,size:17,color:Color(0xFF245A8A))]),
  ])))));
  Widget _meta(IconData icon,String text)=>Row(mainAxisSize:MainAxisSize.min,children:[Icon(icon,size:13,color:muted),const SizedBox(width:4),Text(text,style:const TextStyle(fontSize:10,color:muted))]);
}

class JobDetailsScreen extends StatelessWidget {
  final Job job; final bool saved; final VoidCallback onSave;
  const JobDetailsScreen({super.key,required this.job,required this.saved,required this.onSave});
  Future<void> _open(BuildContext context,String value) async {
    final uri=Uri.parse(value);
    if(!await launchUrl(uri,mode:LaunchMode.externalApplication) && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Could not open official website.')));
    }
  }
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Job details'),actions:[IconButton(onPressed:onSave,icon:Icon(saved?Icons.bookmark:Icons.bookmark_border))]),body:ListView(padding:const EdgeInsets.all(20),children:[
    Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:ink,borderRadius:BorderRadius.circular(20)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('RECRUITMENT NOTICE',style:TextStyle(color:Colors.white70,fontSize:11,letterSpacing:1)),const SizedBox(height:10),Text(job.title,style:const TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.bold)),const SizedBox(height:8),Text(job.organization,style:const TextStyle(color:Colors.white70))]),
    const SizedBox(height:20),_detail('Vacancies',job.vacancies),_detail('Qualification',job.qualification),_detail('Location',job.location),_detail('Last date',job.lastDate),_detail('Salary',job.salary),
    const SizedBox(height:16),const Text('About this notice',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17,color:ink)),const SizedBox(height:8),Text(job.description,style:const TextStyle(height:1.5,color:Color(0xFF526174))),
    const SizedBox(height:12),Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:const Color(0xFFFFF5DF),borderRadius:BorderRadius.circular(12)),child:const Text('Important: This starter contains sample listings. Verify every detail in the official notification before applying.',style:TextStyle(fontSize:12,color:Color(0xFF76520B)))),
    const SizedBox(height:20),FilledButton.icon(onPressed:()=>_open(context,job.applyUrl),icon:const Icon(Icons.open_in_new),label:const Text('Apply on official website')),OutlinedButton.icon(onPressed:()=>_open(context,job.notificationUrl),icon:const Icon(Icons.picture_as_pdf_outlined),label:const Text('Official notification / website')),
  ]));
  Widget _detail(String label,String value)=>Padding(padding:const EdgeInsets.symmetric(vertical:9),child:Row(children:[Expanded(child:Text(label,style:const TextStyle(color:muted))),Expanded(child:Text(value,textAlign:TextAlign.end,style:const TextStyle(color:ink,fontWeight:FontWeight.w600)))]));
}

class SavedScreen extends StatelessWidget {
  final Set<String> saved; final void Function(String) onSave;
  const SavedScreen({super.key,required this.saved,required this.onSave});
  @override
  Widget build(BuildContext context){final jobs=demoJobs.where((j)=>saved.contains(j.id)).toList();return Scaffold(appBar:AppBar(title:const Text('Saved jobs',style:TextStyle(fontWeight:FontWeight.bold))),body:jobs.isEmpty?const Center(child:Text('Your saved jobs will appear here.',style:TextStyle(color:muted))):ListView(padding:const EdgeInsets.all(20),children:jobs.map((j)=>JobCard(job:j,saved:true,onSave:()=>onSave(j.id))).toList());}
}

class UpdatesScreen extends StatelessWidget {
  const UpdatesScreen({super.key});
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Exam updates',style:TextStyle(fontWeight:FontWeight.bold))),body:ListView(padding:const EdgeInsets.all(20),children:const[
    _UpdateTile(icon:Icons.assignment_outlined,title:'Admit cards',subtitle:'Official admit card updates will appear here.'),
    _UpdateTile(icon:Icons.bar_chart,title:'Results',subtitle:'Exam results and merit lists.'),
    _UpdateTile(icon:Icons.fact_check_outlined,title:'Answer keys',subtitle:'Provisional and final answer keys.'),
    _UpdateTile(icon:Icons.event,title:'Exam calendar',subtitle:'Upcoming exam dates and schedules.'),
  ]));
}
class _UpdateTile extends StatelessWidget {
  final IconData icon; final String title,subtitle;
  const _UpdateTile({required this.icon,required this.title,required this.subtitle});
  @override
  Widget build(BuildContext context)=>Card(color:Colors.white,elevation:0,child:ListTile(leading:CircleAvatar(backgroundColor:const Color(0xFFEAF0F8),child:Icon(icon,color:ink)),title:Text(title,style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text(subtitle)));
}
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('My profile',style:TextStyle(fontWeight:FontWeight.bold))),body:ListView(padding:const EdgeInsets.all(20),children:const[
    CircleAvatar(radius:34,child:Icon(Icons.person,size:34)),SizedBox(height:12),Center(child:Text('Welcome to Sarkari Jobs',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:ink))),SizedBox(height:20),
    _UpdateTile(icon:Icons.tune,title:'Job preferences',subtitle:'Set your state, qualification and categories.'),
    _UpdateTile(icon:Icons.language,title:'Language',subtitle:'Hindi / English – setup placeholder.'),
    _UpdateTile(icon:Icons.privacy_tip_outlined,title:'Privacy & terms',subtitle:'Add your published policy before launch.'),
  ]));
}
