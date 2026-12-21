import fileinput
import os as module_os
import pathlib
import re as module_regularexpression
import shutil
import subprocess
import sys as module_sys
import time
import urllib.request
from pathlib import Path
from zipfile import ZipFile

import matplotlib.pyplot as plt
import numpy as np
import requests as module_requests
from bs4 import BeautifulSoup

class Web_Scraper:

    def __init__(self):
        self.set_github_variables()
        self.set_compiler_variables()
        self.create_full_github_link()

    def set_github_variables(self):
        self.github_link_search_full = ""
        self.github_link_search_first_half = "https://www.github.com/search?q="
        self.github_link_search_second_half = "&type=repositories&p="
        self.github_link_search_query_parameters = ['language:C', 'stars:200..500'] 

    def set_compiler_variables(self):
        self.c_compilers_names = ['gcc']
        
        x86_64_arch = [
            # https://wiki.osdev.org/CPU_Registers_x86-64#General_Purpose_Registers
                # 64-bit
            ['rax', 0], ['rbx', 0], ['rcx', 0], ['rdx', 0], ['rsi', 0], ['rdi', 0], ['rsp', 0], ['rbp', 0],
            ['r8', 0], ['r9', 0], ['r10', 0], ['r11', 0], ['r12', 0], ['r13', 0], ['r14', 0], ['r15', 0],

                # 32-bit
            ['eax', 0], ['ebx', 0], ['ecx', 0], ['edx', 0], ['esi', 0], ['edi', 0], ['esp', 0], ['ebp', 0],
            ['r8d', 0], ['r9d', 0], ['r10d', 0], ['r11d', 0], ['r12d', 0], ['r13d', 0], ['r14d', 0], ['r15d', 0],

                # 16-bit
            ['ax', 0], ['bx', 0], ['cx', 0], ['dx', 0], ['si', 0], ['di', 0], ['sp', 0], ['bp', 0],
            ['r8w', 0], ['r9w', 0], ['r10w', 0], ['r11w', 0], ['r12w', 0], ['r13w', 0], ['r14w', 0], ['r15w', 0],

                # 16-bit's high 8-bit
            ['ah', 0], ['bh', 0], ['ch', 0], ['dh', 0],

                # 8-bit
            ['al', 0], ['bl', 0], ['cl', 0], ['dl', 0], ['sil', 0], ['dil', 0], ['spl', 0], ['bpl', 0],
            ['r8b', 0], ['r9b', 0], ['r10b', 0], ['r11b', 0], ['r12b', 0], ['r13b', 0], ['r14b', 0], ['r15b', 0],

            # https://wiki.osdev.org/CPU_Registers_x86-64#Pointer_Registers
                # Pointer (64-bit, 16-bit, 8-bit)
            ['rip', 0], ['eip', 0], ['ip', 0]
        ]


        # https://azeria-labs.com/arm-data-types-and-registers-part-2/
        arm_arch = {'arm': [
            ['r0', 0], ['r1', 0], ['r2', 0], ['r3', 0], ['r4', 0], ['r5', 0], ['r6', 0], ['r7', 0],
            ['r8', 0], ['r9', 0], ['r10', 0], ['r11', 0], ['r12', 0], ['r13', 0], ['r14', 0], ['r15', 0]
        ]}

        # https://en.wikichip.org/wiki/risc-v/registers
        riscv_abi_arch = [
            [['zero'], 0], 
            [['ra'], 0], 
            [['sp'], 0], 
            [['gp'], 0],
            [['tp'], 0], 
            [['t0'], 0], [['t1'], 0], [['t2'], 0],
            [['s0', 'fp'], 0],
            [['s1'], 0],
            [['a0'], 0], [['a1'], 0], 
            [['a2'], 0], [['a3'], 0], [['a4'], 0], [['a5'], 0], [['a6'], 0], [['a7'], 0],
            [['s2'], 0], [['s3'], 0], [['s4'], 0], [['s5'], 0], [['s6'], 0], [['s7'], 0], [['s8'], 0], [['s9'], 0], [['s10'], 0], [['s11'], 0],
            [['t3'], 0], [['t4'], 0], [['t5'], 0], [['t6'], 0]
            #[['ft0'], 0], [['ft1'], 0], [['ft2'], 0], [['ft3'], 0], [['ft4'], 0], [['ft5'], 0], [['ft6'], 0], [['ft7'], 0],
            #[['fs0'], 0], [['fs1'], 0],
            #[['fa0'], 0], [['fa1'], 0],
            #[['fa2'], 0], [['fa3'], 0], [['fa4'], 0], [['fa5'], 0], [['fa6'], 0], [['fa7'], 0],
            #[['fs2'], 0], [['fs3'], 0], [['fs4'], 0], [['fs5'], 0], [['fs6'], 0], [['fs7'], 0], [['fs8'], 0], [['fs9'], 0], [['fs10'], 0], [['fs11'], 0], 
            #[['ft8'], 0], [['ft9'], 0], [['ft10'], 0], [['ft11'], 0]
        ]

        riscv_arch = [
            ['x0', 0], ['x1', 0], ['x2', 0], ['x3', 0],
            ['x4', 0], ['x5', 0], ['x6', 0], ['x7', 0],
            ['x8', 0], ['x9', 0], ['x10', 0], ['x11', 0],
            ['x12', 0], ['x13', 0], ['x14', 0], ['x15', 0],
            ['x16', 0], ['x17', 0], ['x18', 0], ['x19', 0],
            ['x20', 0], ['x21', 0], ['x22', 0], ['x23', 0],
            ['x24', 0], ['x25', 0], ['x26', 0], ['x27', 0],
            ['x28', 0], ['x29', 0], ['x30', 0], ['x31', 0]
        ]

        self.architectures_dict = [riscv_abi_arch]

    def create_full_github_link(self):
        self.github_link_search_full = self.github_link_search_first_half

        for index, parameter in enumerate(self.github_link_search_query_parameters):
            self.github_link_search_full = self.github_link_search_full + parameter
            if (index != len(self.github_link_search_query_parameters)-1):
                self.github_link_search_full = self.github_link_search_full + '+'

        self.github_link_search_full = self.github_link_search_full + self.github_link_search_second_half
        print(self.github_link_search_full)





    def search_page_loop(self):

        self.num_files_analyzed = 0
        self.num_repos_analyzed = 0

        self.access_github_search_results_page(self.github_link_search_full + str(1))
        self.parse_payload_search_page_info_repos()
        self.get_num_page_search()

        if (self.num_repos_analyzed > 0):
            self.num_repos_analyzed = 0

        controlled_test = 0
        for page_number in range(2, 3):
            time.sleep(5)

            self.access_github_search_results_page(self.github_link_search_full + str(page_number))
            self.parse_payload_search_page_info_repos()

            # Small repositories only
            for repo in self.info_repos_page:
                controlled_test = controlled_test + 1

                # Ignore the ones that apparently have a entire copy of linux kernel inside??????????????
                if (repo.get('repo_name').find('kernel') != -1):
                    continue

                repo_name = repo.get('repo_name')
                path_to_assembly = './assembly/' + repo_name + '/'

                self.access_github_search_results_page(repo.get('github_link'))

                # Parse the http address of the zip of project
                teste = module_regularexpression.search('(?<=\"zipballUrl\":\").*?(?=\")', self.json_content).group(0)
                self.access_github_search_results_page('https://github.com' + teste)

                
                # Download the file from `url` and save it locally under `file_name`:
                urllib.request.urlretrieve('https://github.com' + teste, './data/static_analysis/' + repo.get('repo_name') + '.zip')
                print('https://github.com' + teste)

            break

        print("Number of repositories analyzed: ", self.num_repos_analyzed)
        print("Number of files analyzed: ", self.num_files_analyzed)



    def access_github_search_results_page(self, github_link):
        while True:
            html_result = module_requests.get(github_link)
            if (html_result.status_code != 200):
                time.sleep(10)
                print('Trying again... ' + str(html_result.status_code))
                continue
            else:
                break

        time.sleep(2)
        self.html_soup = BeautifulSoup(html_result.content, 'html.parser')
        self.json_content = BeautifulSoup(html_result.content, 'html.parser').prettify()


    def get_num_page_search(self):
        self.num_pages_search_result = module_regularexpression.search('(?<=\"page_count\":).*?(?=,)', self.json_content).group(0)
        if self.num_pages_search_result is not None:
            self.num_pages_search_result = int(self.num_pages_search_result)




    def parse_payload_search_page_info_repos(self):

        # Filter every "repository" data from the json payload
        list_repos_page = module_regularexpression.findall('\"repository\":{.*?}', self.json_content)

        # Save important info about each repo from search page
        self.info_repos_page = []
        for x, infos_repo in enumerate(list_repos_page):
            important_info_repo = dict()
   
            author_name = module_regularexpression.search('(?<=\"owner_login\":\").*?(?=\")', list_repos_page[x]).group(0)
            #print(author_name)

            repo_name = module_regularexpression.search('(?<=\"name\":\").*?(?=\")', list_repos_page[x]).group(0)
            #print(repo_name)

            repo_github_link = "https://github.com/" + author_name + "/" + repo_name
            #print(repo_github_link)

            important_info_repo = {'repo_name': repo_name, 'author_name': author_name, 'github_link': repo_github_link}
            self.info_repos_page.append(important_info_repo)

        self.num_repos_analyzed = self.num_repos_analyzed + len(self.info_repos_page)
        for info_repo in self.info_repos_page:
            print(info_repo)







def main():
    scraper = Web_Scraper()
    scraper.search_page_loop()

if __name__ == "__main__":
    main()
